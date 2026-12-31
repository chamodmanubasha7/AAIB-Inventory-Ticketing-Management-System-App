<?php

namespace App\Controllers\Api;

use App\Models\AllocationModel;
use App\Models\AssetHistoryModel;
use App\Models\AssetModel;
use App\Models\BranchModel;
use App\Models\CategoryModel;
use App\Models\DepartmentModel;
use App\Models\LocationModel;
use App\Models\MaintenanceModel;
use App\Models\StockItemModel;
use App\Models\SupplierModel;
use App\Models\TicketModel;

class AssetController extends BaseController
{
    public function index()
    {
        $f = $this->listFilters();

        return $this->ok(['f' => $f, 'suppliers' => model(SupplierModel::class)->options()] + $this->choices() + $this->paged(model(AssetModel::class)->search($f)));
    }

    private function listFilters(): array
    {
        return $this->filters('category_id', 'branch_id', 'department_id', 'status', 'condition', 'active', 'supplier_id', 'purchased_from', 'purchased_to', 'warranty');
    }

    /** Exports exactly the records that the filtered list shows. */
    public function export(string $type)
    {
        $f    = $this->listFilters();
        $text = static fn (string $heading, string $format = 'text') => [$heading, $format];
        $cols = ['asset_code' => $text('Asset ID'), 'name' => $text('Name'), 'category_name' => $text('Category'), 'serial_number' => $text('Serial no.'), 'model' => $text('Model'), 'manufacturer' => $text('Manufacturer'),
            'branch_name' => $text('Branch'), 'department_name' => $text('Department'), 'location_name' => $text('Location'), 'asset_condition' => $text('Condition', 'label'), 'status' => $text('Status', 'label')];
        if ($type === 'excel') {
            $cols += ['description' => $text('Description'), 'holder_name' => $text('Held by'), 'supplier_name' => $text('Supplier'), 'invoice_no' => $text('Invoice no.'), 'purchase_date' => $text('Purchased', 'date'),
                'purchase_cost' => $text('Cost (' . setting('currency') . ')', 'money'), 'warranty_start' => $text('Warranty start', 'date'), 'warranty_expiry' => $text('Warranty expiry', 'date'), 'created_at' => $text('Registered', 'datetime')];
        }
        $limit = service('export')->limit($type, count($cols));
        $rows  = model(AssetModel::class)->search($f)->findAll($limit + 1);
        $more  = count($rows) > $limit;
        $rows  = array_slice($rows, 0, $limit);
        $total = $more ? model(AssetModel::class)->search($f)->countAllResults() : count($rows);
        service('export')->record('asset-list', 'Asset records', $type, $this->criteria($f), count($rows));
        $data = ['report' => ['title' => 'Asset records', 'about' => 'Assets of the filtered list.', 'columns' => $cols], 'rows' => $rows, 'total' => $total, 'criteria' => $this->criteria($f), 'truncated' => $more];

        return service('export')->{$type}($data, 'assets-' . date('Ymd-His'));
    }

    private function criteria(array $f): string
    {
        $out = [];
        foreach (['branch_id' => ['Branch', BranchModel::class], 'category_id' => ['Category', CategoryModel::class], 'department_id' => ['Department', DepartmentModel::class], 'supplier_id' => ['Supplier', SupplierModel::class]] as $key => [$name, $class]) {
            if ($f[$key] !== '') {
                $out[] = "{$name}: " . (model($class)->find((int) $f[$key])['name'] ?? '–');
            }
        }
        foreach (['status' => 'Status', 'condition' => 'Condition', 'purchased_from' => 'Purchased from', 'purchased_to' => 'Purchased to', 'warranty' => 'Warranty', 'q' => 'Search'] as $key => $name) {
            if ($f[$key] !== '') {
                $out[] = "{$name}: " . (in_array($key, ['status', 'condition'], true) ? label($f[$key]) : $f[$key]);
            }
        }
        if ($f['active'] === '0') {
            $out[] = 'Inactive assets';
        }

        return $out ? implode(' · ', $out) : 'No filters';
    }

    /** Timeline of one asset, or of all assets the user may see. */
    public function history(?int $id = null)
    {
        $f = $this->filters('activity', 'branch_id', 'from', 'to');
        $a = $id === null ? null : $this->asset($id);

        return $this->ok(['a' => $a, 'f' => $f, 'branches' => model(BranchModel::class)->options()]
            + $this->paged(model(AssetHistoryModel::class)->search($f + ['asset_id' => (string) $id])));
    }

    /**
     * Finds one asset by the number or serial number that the phone has scanned. Whoever may see the register gets the
     * record; others only what the catalogue shows, for equipment of their branch or in their hands.
     */
    public function lookup()
    {
        $code = $this->request->getGet('code');
        $code = is_string($code) ? trim($code) : '';
        if ($code === '' || mb_strlen($code) > 100) {
            throw new \App\Exceptions\ApiException(422, 'Scan or enter an asset number.', 'invalid', ['code' => 'Scan or enter an asset number.']);
        }
        $auth = service('auth');
        $rows = model(AssetModel::class)->detailed()->groupStart()->where('assets.asset_code', $code)->orWhere('assets.serial_number', $code)->groupEnd()->orderBy('assets.id')->findAll(20);
        $rows = array_values(array_filter($rows, static fn ($a) => $auth->inScope($a['branch_id']) || (int) $a['branch_id'] === (int) $auth->user()['branch_id'] || (int) $a['holder_id'] === $auth->id()));
        $a    = $this->must($rows[0] ?? null);
        $full = can('assets.view') && $auth->inScope($a['branch_id']);
        $mine = (int) $a['holder_id'] === $auth->id();
        $show = ['id', 'asset_code', 'name', 'description', 'model', 'manufacturer', 'serial_number', 'asset_condition', 'status', 'category_name', 'branch_name', 'location_name'];

        return $this->ok(['a' => array_intersect_key($a, array_flip($full ? [...$show, 'warranty_expiry', 'department_name', 'holder_name'] : $show)), 'full' => $full, 'mine' => $mine,
            'requestable' => can('requests.create') && $a['status'] === 'available' && $a['is_active'] && (int) $a['branch_id'] === (int) $auth->user()['branch_id']]);
    }

    /** Free equipment an ordinary employee may request. */
    public function catalogue()
    {
        $f = $this->filters('category_id');

        return $this->ok(['f' => $f, 'categories' => model(CategoryModel::class)->options(), 'stock' => model(StockItemModel::class)->availableAt((int) service('auth')->user()['branch_id'], $f['q'], $f['category_id'])] + $this->paged(model(AssetModel::class)->catalogue($f)));
    }

    private function choices(?array $a = null): array
    {
        return [
            'categories'  => model(CategoryModel::class)->optionsFor('asset', $a['category_id'] ?? null),
            'branches'    => model(BranchModel::class)->options('name', $a['branch_id'] ?? null),
            'departments' => model(DepartmentModel::class)->options('name', $a['department_id'] ?? null),
        ];
    }

    private function asset(int $id): array
    {
        $a = $this->must(model(AssetModel::class)->detailed()->where('assets.id', $id)->first());
        $this->must(service('auth')->inScope($a['branch_id']));

        return $a;
    }

    public function show(int $id)
    {
        $model = model(AssetModel::class);

        return $this->ok([
            'a' => $this->asset($id), 'files' => $model->files($id), 'history' => $model->history($id),
            'allocations' => model(AllocationModel::class)->detailed()->where('asset_allocations.asset_id', $id)->orderBy('asset_allocations.id', 'DESC')->findAll(20),
            'maintenance' => can('maintenance.view', 'maintenance.manage') ? $this->jobs(model(MaintenanceModel::class)->detailed()->where('maintenance_records.asset_id', $id)->orderBy('maintenance_records.id', 'DESC')->findAll(20)) : [],
            'tickets' => model(TicketModel::class)->ofAsset($id),
        ]);
    }

    public function create()
    {
        return $this->ok(['a' => null, 'suppliers' => model(SupplierModel::class)->options(), 'locations' => model(LocationModel::class)->grouped(service('auth')->branchScope())] + $this->choices());
    }

    public function edit(int $id)
    {
        $a = $this->asset($id);

        return $this->ok(['a' => $a, 'suppliers' => model(SupplierModel::class)->options('name', $a['supplier_id']), 'locations' => model(LocationModel::class)->grouped((int) $a['branch_id'], $a['location_id'])] + $this->choices($a));
    }

    private function input(?array $a): array
    {
        $id    = (int) ($a['id'] ?? 0);
        $rules = [
            'name'            => ['Asset name', 'required|max_length[150]'],
            'category_id'     => ['Category', 'required|is_not_unique[categories.id]'],
            'description'     => ['Description', 'permit_empty|max_length[2000]'],
            'serial_number'   => ['Serial number', "permit_empty|max_length[100]|is_unique[assets.serial_number,id,{$id}]"],
            'model'           => ['Model', 'permit_empty|max_length[120]'],
            'manufacturer'    => ['Manufacturer', 'permit_empty|max_length[120]'],
            'purchase_date'   => ['Purchase date', 'permit_empty|valid_date[Y-m-d]'],
            'purchase_cost'   => ['Purchase cost', 'permit_empty|decimal|greater_than_equal_to[0]|less_than[1000000000000]'],
            'invoice_no'      => ['Invoice number', 'permit_empty|max_length[80]'],
            'supplier_id'     => ['Supplier', 'permit_empty|is_not_unique[suppliers.id]'],
            'warranty_start'  => ['Warranty start', 'permit_empty|valid_date[Y-m-d]'],
            'warranty_expiry' => ['Warranty expiry', 'permit_empty|valid_date[Y-m-d]'],
            'department_id'   => ['Department', 'permit_empty|is_not_unique[departments.id]'],
            'location_id'     => ['Location', 'permit_empty|is_not_unique[locations.id]'],
        ];
        if (! $a) {
            $rules['branch_id']       = ['Branch', 'required|is_not_unique[branches.id]'];
            $rules['asset_condition'] = ['Condition', 'required|in_list[' . implode(',', config('Aaib')->assetConditions) . ']'];
        }
        $data = $this->check($rules);
        if (! $a) {
            $this->must(service('auth')->inScope($data['branch_id']));
        }

        return $data;
    }

    private function assertDates(array $data): void
    {
        if ($data['warranty_start'] && $data['warranty_expiry'] && $data['warranty_expiry'] < $data['warranty_start']) {
            throw new \App\Exceptions\BusinessException('The warranty cannot expire before it starts.');
        }
    }

    public function store()
    {
        $data = $this->input(null);

        return $this->act(function () use ($data) {
            $this->assertDates($data);
            $id = service('assets')->create($data);
            service('uploads')->attach($this->uploads('files'), 'assets', 'asset_files', ['asset_id' => $id]);

            return $id;
        }, 'Asset registered.', static fn ($id) => 'assets/' . $id);
    }

    public function update(int $id)
    {
        $data = $this->input($this->asset($id));

        return $this->act(function () use ($id, $data) {
            $this->assertDates($data);
            service('assets')->edit($id, $data);
            service('uploads')->attach($this->uploads('files'), 'assets', 'asset_files', ['asset_id' => $id]);
        }, 'Asset saved.', 'assets/' . $id);
    }

    public function status(int $id)
    {
        $this->asset($id);

        return $this->act(fn () => service('assets')->setStatus($id, $this->post('status'), $this->post('asset_condition'), $this->post('note')), 'Asset status updated.');
    }

    public function dispose(int $id)
    {
        $this->asset($id);

        return $this->act(fn () => service('assets')->dispose($id, $this->post('reason')), 'Asset disposed. Its history stays available.');
    }

    public function active(int $id)
    {
        $on = $this->wanted((bool) $this->asset($id)['is_active']);

        return $this->act(static fn () => service('assets')->setActive($id, $on), $on ? 'Asset activated.' : 'Asset deactivated.');
    }

    /** Assets with their history are never erased: "delete" takes them out of use. */
    public function delete(int $id)
    {
        $this->asset($id);

        return $this->act(static fn () => service('assets')->setActive($id, false), 'Asset deactivated. Its history stays available.', 'assets');
    }

    public function deleteFile(int $id, int $fileId)
    {
        $this->asset($id);
        $db   = db_connect();
        $file = $this->must($db->table('asset_files')->where(['id' => $fileId, 'asset_id' => $id])->get()->getRowArray());
        $db->table('asset_files')->where('id', $fileId)->delete();
        service('uploads')->remove('assets', $file['stored_name']);
        service('assets')->history($id, 'file', "File “{$file['original_name']}” removed");
        service('audit')->log('asset_file_deleted', 'assets', $id, $file['original_name']);

        return $this->ok(null, 'File removed.');
    }
}
