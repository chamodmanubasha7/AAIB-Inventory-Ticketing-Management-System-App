import 'package:material_ui/material_ui.dart';

import '../filters.dart';
import '../form.dart';
import '../ui.dart';
import 'shared.dart';
import 'tickets.dart' show ticketRows;

SitePage assetsPage(Site p) {
  final f = p.f;
  final export = Uri(queryParameters: {for (final e in f.entries) if (e.value is String && !blank(e.value) && e.key != 'sort' && e.key != 'dir') e.key: '${e.value}'}).query;
  return SitePage(
    'Assets',
    actions: [
      Download('assets/export/excel${export.isEmpty ? '' : '?$export'}', 'Excel', icon: 'file-earmark-spreadsheet'),
      Download('assets/export/pdf${export.isEmpty ? '' : '?$export'}', 'PDF', icon: 'file-earmark-pdf'),
      if (p.can('assets.manage')) go('assets/create', 'Add asset', icon: 'plus-lg', look: ButtonLook.primary),
    ],
    content: [
      listPanel(
        p,
        FilterBar(p, {
          'category_id': Filter('All categories', p.d['categories']),
          ...p.branchFilter,
          'department_id': Filter('All departments', p.d['departments']),
          'status': Filter('All statuses', p.labels('assetStatuses')),
          'condition': Filter('All conditions', p.labels('assetConditions')),
          'active': const Filter('Active', {'0': 'Inactive'}),
        }, placeholder: 'ID, name, serial no., supplier', more: {
          'supplier_id': Filter('All suppliers', p.d['suppliers']),
          'warranty': const Filter('Any warranty', {'30': 'Ends within 30 days', '60': 'Ends within 60 days', '90': 'Ends within 90 days', 'expired': 'Expired', 'none': 'No warranty date'}),
          'purchased_from': const Filter('Bought', null),
          'purchased_to': const Filter('to', null),
        }),
        const [H('Asset', sort: 'name'), H('Asset ID', sort: 'code'), H('Category', sort: 'category'), H('Branch', sort: 'branch'), 'Condition', H('Status', sort: 'status'), 'Held by'],
        (rows) => [
          for (final a in rows)
            [Strong('assets/${a.text('id')}', a.text('name'), blank(a['serial_number']) ? a['model'] : 'S/N ${a.text('serial_number')}'), a['asset_code'], a['category_name'], sub(a['branch_name'], a['location_name']), label(a['asset_condition']), status(a['status']), a['holder_name']],
        ],
        empty('No assets found', 'Change the filters or add an asset.', 'pc-display'),
      ),
    ],
  );
}

SitePage assetPage(Site p) {
  final d = p.d;
  final a = d.object('a');
  final id = a.text('id');
  final live = a['status'] != 'disposed';
  final active = a.flag('is_active');
  final manage = p.can('assets.manage');
  final allocations = d.list('allocations');
  final maintenance = d.list('maintenance');
  final costs = p.can('maintenance.costs');
  final expired = !blank(a['warranty_expiry']) && a.text('warranty_expiry').compareTo(today()) < 0;
  return SitePage(
    a.text('name'),
    back: const [('/assets', 'Assets')],
    intro: inline([a['asset_code'], status(a['status']), if (!active) status('inactive')]),
    actions: [
      if (live && active) ...[
        if (a['status'] == 'available' && p.can('allocations.manage')) go('allocations/create?asset=$id', 'Issue', icon: 'person-check', look: ButtonLook.primary),
        if (const ['available', 'damaged'].contains(a['status']) && p.can('transfers.manage')) go('transfers/create?asset=$id', 'Transfer', icon: 'arrow-left-right'),
        if (a['status'] != 'lost' && p.can('maintenance.manage')) go('maintenance/create?asset=$id', 'Maintenance', icon: 'tools') else if (p.can('maintenance.request')) go('maintenance/requests/create?asset=$id', 'Request maintenance', icon: 'tools'),
        if (p.can('tickets.create')) go('tickets/create?asset=$id', 'Report problem', icon: 'ticket-detailed'),
      ],
      if (live && manage) go('assets/edit/$id', 'Edit', icon: 'pencil'),
    ],
    content: [
      panel('Details', [
        body(facts({
          'Category': a['category_name'], 'Serial number': a['serial_number'], 'Model': a['model'], 'Manufacturer': a['manufacturer'], 'Condition': label(a['asset_condition']), 'Branch': a['branch_name'], 'Department': a['department_name'], 'Location': a['location_name'],
          'Held by': blank(a['holder_id']) ? null : link(p.can('allocations.view') ? 'allocations/${a.text('allocation_id')}' : null, a['holder_name']),
          'Purchase date': date(a['purchase_date']), 'Purchase cost': p.money(a['purchase_cost']), 'Invoice number': a['invoice_no'],
          'Supplier': link(blank(a['supplier_id']) ? null : 'suppliers/${a.text('supplier_id')}', a['supplier_name']),
          'Warranty': blank(a['warranty_start']) && blank(a['warranty_expiry']) ? null : '${date(a['warranty_start'])} to ${date(a['warranty_expiry'])}${expired ? ' (expired)' : ''}',
          'Next service': date(a['next_service_date']), 'Registered': dateTime(a['created_at']), 'Registered by': a['creator_name'], 'Last updated': dateTime(a['updated_at']),
          if (!live) ...{'Disposed on': date(a['disposed_at']), 'Disposal reason': a['disposal_reason']},
        })),
        if (!blank(a['description'])) body(prose(a['description']), line: true),
      ]),
      panel('Pictures and documents', [if (d.list('files').isEmpty) empty('No files', '', 'paperclip') else body(FileList('asset', d.list('files'), deleteAsset: manage ? id : null))]),
      panel('Allocation history', [
        if (allocations.isEmpty)
          empty('Never allocated', '', 'person-check')
        else
          SiteTable(const ['Employee', 'Allocation', 'Issued', 'Returned', 'Status'], [for (final x in allocations) [x['user_name'], link(p.can('allocations.view') ? 'allocations/${x.text('id')}' : null, x['allocation_no']), date(x['issued_at']), date(x['returned_at']), status(x['status'])]]),
      ]),
      panel('Tickets', more: d.list('tickets').isEmpty ? null : ('tickets?asset_id=$id', 'Show all'), [if (d.list('tickets').isEmpty) empty('No tickets you may see', '', 'ticket-detailed') else ticketRows(p, d.list('tickets'))]),
      if (p.can('maintenance.view', 'maintenance.manage'))
        panel('Maintenance history', more: ('maintenance/history?asset_id=$id', 'Timeline'), [
          if (maintenance.isEmpty)
            empty('No maintenance recorded', '', 'tools')
          else
            SiteTable(['Maintenance', 'Type', 'Date', 'Status', if (costs) num_('Cost')], [for (final m in maintenance) [Strong('maintenance/${m.text('id')}', m['maintenance_no']), label(m['maintenance_type']), date(m['completed_at'] ?? m['scheduled_date']), status(m['status']), if (costs) p.money(m['total_cost'])]]),
        ]),
      if (live && manage)
        panel('Update status', [
          SiteForm('POST /assets/$id/status', [
            SiteField(FieldType.select, 'status', 'Status', p.isOne('manualAssetStatuses', a['status']) ? a['status'] : null, required: true, options: p.labels('manualAssetStatuses')),
            SiteField(FieldType.select, 'asset_condition', 'Condition', a['asset_condition'], required: true, options: p.labels('assetConditions')),
            const SiteField(FieldType.textarea, 'note', 'Reason', null, required: true, rows: 2, hint: '“Allocated” and “Under maintenance” are set by those processes.'),
          ], const [Submit('Update', look: ButtonLook.plain)]),
        ]),
      panel('History', more: ('assets/$id/history', 'Show all'), [
        body(timeline([
          for (final h in d.list('history'))
            (blank(h['reference_no']) ? h.text('description') : sub(h['description'], link(h.textOrNull('reference_link'), h['reference_no'])), '${h['full_name'] ?? 'System'}, ${dateTime(h['created_at'])}'),
        ])),
      ]),
      if (live && p.can('assets.dispose'))
        panel('Dispose', [
          SiteForm('POST /assets/$id/dispose', const [SiteField(FieldType.textarea, 'reason', 'Reason and approval reference', null, required: true, rows: 2)], const [Submit('Dispose of asset', look: ButtonLook.danger)], confirm: 'Dispose of ${a.text('asset_code')}? This cannot be undone.'),
        ]),
      if (live && manage) activeButton('/assets/$id/active', active, on: 'Activate asset', off: 'Deactivate asset', confirm: 'Deactivate this asset? It disappears from lists and cannot be issued.'),
    ],
  );
}

SitePage assetFormPage(Site p) {
  final d = p.d;
  final a = d['a'] == null ? null : d.object('a');
  return SitePage(
    a == null ? 'Add asset' : 'Edit ${a.text('asset_code')}',
    back: const [('/assets', 'Assets')],
    intro: a == null ? 'The asset ID is generated when you save.' : 'Use a transfer to move the asset to another branch, and “Update status” on its page to change condition or status.',
    content: [
      formPanel(a == null ? 'POST /assets' : 'PUT /assets/${a.text('id')}', [
        part('Identification'),
        SiteField(FieldType.text, 'name', 'Asset name', a?['name'], required: true),
        SiteField(FieldType.select, 'category_id', 'Category', a?['category_id'], required: true, options: d['categories']),
        SiteField(FieldType.text, 'serial_number', 'Serial number', a?['serial_number']),
        SiteField(FieldType.text, 'model', 'Model', a?['model']),
        SiteField(FieldType.text, 'manufacturer', 'Manufacturer', a?['manufacturer']),
        SiteField(FieldType.textarea, 'description', 'Description', a?['description']),
        part('Place and condition'),
        if (a == null) ...[
          SiteField(FieldType.select, 'branch_id', 'Branch', p.session.user['branch_id'], required: true, options: d['branches']),
          SiteField(FieldType.select, 'asset_condition', 'Condition', 'good', required: true, options: p.labels('assetConditions')),
        ],
        SiteField(FieldType.select, 'department_id', 'Department', a?['department_id'], options: d['departments'], empty: 'None'),
        SiteField(FieldType.select, 'location_id', 'Location', a?['location_id'], options: d['locations'], empty: 'Not set'),
        part('Purchase and warranty'),
        SiteField(FieldType.date, 'purchase_date', 'Purchase date', a?['purchase_date']),
        SiteField(FieldType.number, 'purchase_cost', 'Purchase cost (${p.setting('currency')})', a?['purchase_cost'], decimals: true, min: 0),
        SiteField(FieldType.text, 'invoice_no', 'Invoice number', a?['invoice_no']),
        SiteField(FieldType.select, 'supplier_id', 'Supplier', a?['supplier_id'], options: d['suppliers'], empty: 'Not set'),
        SiteField(FieldType.date, 'warranty_start', 'Warranty start', a?['warranty_start']),
        SiteField(FieldType.date, 'warranty_expiry', 'Warranty expiry', a?['warranty_expiry']),
        part('Pictures and documents'),
        files(text: 'Add files', hint: 'Pictures up to 5 MB; PDF, Word, Excel or text up to 10 MB.'),
      ], 'Save asset'),
    ],
  );
}

SitePage cataloguePage(Site p) {
  final request = p.can('requests.create');
  final rows = p.d.list('rows');
  final stock = p.d.list('stock');
  return SitePage(
    'Available equipment',
    intro: 'Equipment of ${p.session.user.text('branch_name')} that can be requested now.',
    content: [
      panel(null, [
        FilterBar(p, {'category_id': Filter('All categories', p.d['categories'])}),
        if (rows.isEmpty)
          empty('No equipment available', request ? 'You can still request any item of a category from “Equipment Requests”.' : '', 'grid')
        else ...[
          tiles([
            for (final a in rows)
              tile(a.text('name'), ['${a.text('asset_code')}, ${a.text('category_name')}', '${a.text('manufacturer')} ${a.text('model')}'.trim().isEmpty ? a.text('location_name') : '${a.text('manufacturer')} ${a.text('model')}'.trim()], [status(a['asset_condition']), if (request) go('requests/create?asset=${a.text('id')}', 'Request')]),
          ]),
          PagerBar(p.d),
        ],
      ]),
      if (stock.isNotEmpty)
        panel('Consumable items in stock', [
          SiteTable(['', num_(''), ''], [for (final i in stock) [sub(i['name'], '${i.text('item_code')}, ${i.text('category_name')}', bold: true), '${number(i['quantity'])} ${i.text('unit')}', if (request) go('requests/create?item=${i.text('id')}', 'Request') else '']]),
        ]),
    ],
  );
}

SitePage assetHistoryPage(Site p) {
  final a = p.d['a'] == null ? null : p.d.object('a');
  return SitePage(
    a == null ? 'Asset history' : 'History of ${a.text('asset_code')}',
    back: a == null ? const [] : [const ('/assets', 'Assets'), ('/assets/${a.text('id')}', a.text('name'))],
    intro: 'Everything that happened to ${a == null ? 'the assets' : a.text('name')}, newest first. Entries cannot be changed or deleted.',
    content: [
      listPanel(
        p,
        FilterBar(p, {'activity': Filter('All activities', labelsOf(p.cfg.object('assetActivities').keys)), if (a == null) ...p.branchFilter}, dates: true, placeholder: a == null ? 'Asset, description, reference' : 'Description, reference'),
        ['Date and time', if (a == null) 'Asset', 'Activity', 'Description', 'Reference', 'User'],
        (rows) => [
          for (final h in rows)
            [dateTime(h['created_at']), if (a == null) Strong('assets/${h.text('asset_id')}', h['asset_name'], h['asset_code']), label(h['event']), h['description'], link(h.textOrNull('reference_link'), h['reference_no']), h['full_name'] ?? 'System'],
        ],
        empty('No history found', 'Change the filters.', 'clock-history'),
      ),
    ],
  );
}

// ---- Stock

SitePage stockPage(Site p) {
  final c = p.d.object('cards');
  final month = '${today().substring(0, 8)}01';
  final manage = p.can('stock.manage');
  return SitePage(
    'Stock',
    actions: [
      go('stock/transactions', 'Transactions', icon: 'clock-history'),
      if (manage) ...[
        go('stock/in', 'Stock in', icon: 'box-arrow-in-down'),
        go('stock/out', 'Stock out', icon: 'box-arrow-up'),
        go('stock/adjust', 'Adjust', icon: 'sliders'),
        go('stock/items/create', 'Add item', icon: 'plus-lg', look: ButtonLook.primary),
      ],
    ],
    content: [
      stats([
        StatCard('Active items', c['items'], 'box-seam', path: 'stock'),
        StatCard('Units in stock', c['units'], 'boxes'),
        StatCard('Low stock', c['low'], 'graph-down-arrow', path: 'stock/low', tone: c.integer('low') > 0 ? 'bad' : 'good'),
        StatCard('Received this month', c['received'], 'box-arrow-in-down', path: 'stock/transactions?type=receive&from=$month'),
        StatCard('Issued this month', c['issued'], 'box-arrow-up', path: 'stock/transactions?type=issue&from=$month'),
        StatCard('Awaiting approval', c['waiting'], 'hourglass-split', path: 'stock/transactions?status=pending', tone: c.integer('waiting') > 0 ? 'warn' : ''),
      ]),
      listPanel(
        p,
        FilterBar(p, {'category_id': Filter('All categories', p.d['categories']), ...p.branchFilter, 'level': const Filter('Any level', {'available': 'In stock', 'low': 'Low stock', 'out': 'Out of stock'}), 'active': const Filter('Active', {'0': 'Inactive'})}, placeholder: 'Item name or ID'),
        [const H('Item', sort: 'name'), const H('Item ID', sort: 'code'), const H('Category', sort: 'category'), num_('In stock', 'quantity'), num_('Minimum'), 'Level'],
        (rows) => [
          for (final i in rows)
            [Strong('stock/items/${i.text('id')}', i['name']), i['item_code'], i['category_name'], boldText(number(i['quantity']), ' ${i.text('unit')}'), number(i['min_quantity']), _level(i.integer('low_count') > 0, toNumber(i['quantity']))],
        ],
        empty('No stock items found', 'Change the filters or add an item.', 'box-seam'),
      ),
    ],
  );
}

StatusBadge _level(bool low, double quantity) => low ? const StatusBadge('low_stock') : quantity > 0 ? const StatusBadge('', text: 'Sufficient', tone: 'good') : const StatusBadge('', text: 'Not stocked');

SitePage lowStockPage(Site p) {
  final manage = p.can('stock.manage');
  return SitePage(
    'Low stock items',
    back: const [('/stock', 'Stock')],
    intro: 'Items at or below the minimum of a branch, the largest shortage first.',
    actions: [if (manage) go('purchases/create', 'New purchase', icon: 'receipt', look: ButtonLook.primary)],
    content: [
      listPanel(
        p,
        FilterBar(p, {'category_id': Filter('All categories', p.d['categories']), ...p.branchFilter}, placeholder: 'Item name or ID'),
        ['Item', 'Category', 'Branch', num_('In stock'), num_('Minimum'), num_('Shortage'), 'Preferred supplier', if (manage) ''],
        (rows) => [
          for (final l in rows)
            [Strong('stock/items/${l.text('id')}', l['name'], l['item_code']), l['category_name'], l['branch_name'], boldText(number(l['quantity']), ' ${l.text('unit')}'), number(l['min_quantity']), number(l['shortage']), l['supplier_name'], if (manage) go('stock/in?item=${l.text('id')}&branch=${l.text('branch_id')}', 'Stock in')],
        ],
        empty('No low stock', 'All items are above their minimum.', 'check2-circle'),
      ),
    ],
  );
}

SitePage stockItemFormPage(Site p) {
  final i = p.d['item'] == null ? null : p.d.object('item');
  return SitePage(i == null ? 'Add stock item' : 'Edit ${i.text('name')}', back: const [('/stock', 'Stock')], content: [
    formPanel(i == null ? 'POST /stock/items' : 'PUT /stock/items/${i.text('id')}', [
      SiteField(FieldType.text, 'name', 'Item name', i?['name'], required: true),
      SiteField(FieldType.select, 'category_id', 'Category', i?['category_id'], required: true, options: p.d['categories']),
      SiteField(FieldType.text, 'unit', 'Unit', i?['unit'] ?? 'pcs', required: true, placeholder: 'pcs, box, ream'),
      SiteField(FieldType.select, 'supplier_id', 'Preferred supplier', i?['supplier_id'], options: p.d['suppliers'], empty: 'None'),
      SiteField(FieldType.textarea, 'description', 'Description', i?['description']),
      if (i != null) SiteField(FieldType.checkbox, 'is_active', 'Active', i.flag('is_active')),
    ], 'Save item'),
  ]);
}

SitePage stockItemPage(Site p) {
  final i = p.d.object('item');
  final id = i.text('id');
  final manage = p.can('stock.manage');
  final levels = p.d.list('levels');
  return SitePage(
    i.text('name'),
    back: const [('/stock', 'Stock')],
    actions: [
      if (manage) ...[
        if (i.flag('is_active')) ...[go('stock/in?item=$id', 'Stock in'), go('stock/out?item=$id', 'Stock out'), go('stock/adjust?item=$id', 'Adjust')],
        go('stock/items/edit/$id', 'Edit', icon: 'pencil', look: ButtonLook.primary),
      ],
    ],
    content: [
      panel(null, [body(facts({'Item ID': i['item_code'], 'Category': i['category_name'], 'Unit': i['unit'], 'Preferred supplier': i['supplier_name'], 'State': status(i.flag('is_active') ? 'active' : 'inactive'), 'Description': i['description']}))]),
      panel('Stock by branch', [
        if (levels.isEmpty)
          empty('Not stocked yet', 'Receive stock to create the first level.', 'box-seam')
        else
          SiteTable(['Branch', num_('In stock'), 'Level', num_('Minimum'), if (manage) ''], [
            for (final l in levels)
              [
                l['branch_name'], boldText(number(l['quantity']), ' ${i.text('unit')}'),
                toNumber(l['quantity']) <= toNumber(l['min_quantity']) ? const StatusBadge('low_stock') : const StatusBadge('', text: 'Sufficient', tone: 'good'),
                l['min_quantity'],
                if (manage) formButton('Change', 'Minimum at ${l.text('branch_name')}', (close) => SiteForm('PUT /stock/items/$id/minimum', [SiteField(FieldType.number, 'min_quantity', 'Minimum', l['min_quantity'], required: true, min: 0)], const [Submit('Save')], hidden: {'branch_id': l['branch_id']}, onDone: close)),
              ],
          ]),
      ]),
      panel('Latest transactions', more: ('stock/transactions?item_id=$id', 'Show all'), [stockTransactions(p, p.d.list('transactions'))]),
    ],
  );
}

Widget stockTransactions(Site p, List<Json> rows, {bool sortable = false}) => rows.isEmpty
    ? empty('No transactions found', '', 'clock-history')
    : SiteTable(
        [H('Transaction', sort: sortable ? 'no' : null), H('Item', sort: sortable ? 'item' : null), 'Type', num_('Quantity', sortable ? 'quantity' : null), num_('Before'), num_('After'), 'Branch', 'Status', H('Date', sort: sortable ? 'date' : null)],
        [
          for (final t in rows)
            [Strong('stock/transactions/${t.text('id')}', t['transaction_no'], t['user_name']), t['item_name'], label(t['type']), boldText('${p.isOne('inboundStock', t['type']) ? '+' : '−'}${number(t['quantity'])}', ''), t['previous_quantity'], t['updated_quantity'], t['branch_name'], status(t['status']), dateTime(t['transaction_date'])],
        ],
      );

SitePage stockTransactionsPage(Site p) => SitePage('Stock history', back: const [('/stock', 'Stock')], content: [
      panel(null, [
        FilterBar(p, {'item_id': Filter('All items', p.d['items']), 'type': Filter('All types', p.labels('stockTypes')), 'status': Filter('All statuses', p.labels('stockStatuses')), ...p.branchFilter}, dates: true, placeholder: 'Number, item, reference'),
        stockTransactions(p, p.d.list('rows'), sortable: true),
        if (p.d.list('rows').isNotEmpty) PagerBar(p.d),
      ]),
    ]);

SitePage stockTransactionPage(Site p) {
  final t = p.d.object('t');
  return SitePage(t.text('transaction_no'), back: const [('/stock/transactions', 'Stock history')], intro: status(t['status']), content: [
    panel(null, [
      body(facts({
        'Item': link('stock/items/${t.text('stock_item_id')}', '${t.text('item_code')} – ${t.text('item_name')}'), 'Type': label(t['type']), 'Quantity': '${t.text('quantity')} ${t.text('unit')}', 'Quantity before': t['previous_quantity'], 'Quantity after': t['updated_quantity'], 'Branch': t['branch_name'], 'Date': dateTime(t['transaction_date']), 'Recorded by': t['user_name'], 'Reason': t['reason'],
        'Reference': blank(t['transfer_id']) ? t['reference_no'] : link(p.can('transfers.view') ? 'transfers/${t.text('transfer_id')}' : null, t['transfer_no']),
        'Invoice number': t['invoice_no'], t['type'] == 'issue' ? 'Issue date' : 'Delivery date': date(t['movement_date']), 'Unit cost': p.money(t['unit_cost']), 'Supplier': t['supplier_name'],
        'Delivery': blank(t['delivery_no']) ? null : link('purchases/${t.text('purchase_id')}', t['delivery_no']), 'Issued to': t['issued_name'], 'Department': t['department_name'], 'Reviewed by': t['reviewer_name'], 'Review note': t['review_note'],
      })),
    ]),
    if (t['status'] == 'pending' && p.can('stock.approve') && t.integer('created_by') != p.session.userId) decision('/stock/history/${t.text('id')}', 'Review this transaction', 'The stock changes when you approve.'),
  ]);
}

SitePage stockMovePage(Site p) {
  final d = p.d;
  final mode = d.text('mode');
  final approval = d.flag('needsApproval');
  return SitePage(
    const {'in': 'Stock in', 'out': 'Stock out'}[mode] ?? 'Adjust stock',
    back: const [('/stock', 'Stock')],
    intro: const {'in': 'Receive items without a purchase record. Use Purchases & Deliveries for ordered goods.', 'out': 'Issue consumables to an employee or department.'}[mode] ?? 'Correct the quantity after a stock count, damage or loss.',
    content: [
      if (approval) alert('info', 'This transaction needs approval. The stock changes after an administrator approves it.'),
      formPanel('POST /stock/${mode == 'adjust' ? 'adjustment' : mode}', [
        SiteField(FieldType.select, 'stock_item_id', 'Item', d['item'], required: true, options: d['items']),
        SiteField(FieldType.select, 'branch_id', 'Branch', blank(d['branch']) || '${d['branch']}' == '0' ? p.session.user['branch_id'] : d['branch'], required: true, options: d['branches']),
        if (mode == 'adjust') const SiteField(FieldType.select, 'direction', 'Direction', null, required: true, options: {'adjust_in': 'Increase', 'adjust_out': 'Decrease'}),
        const SiteField(FieldType.number, 'quantity', 'Quantity', null, required: true, min: 1),
        if (mode == 'in') ...[
          SiteField(FieldType.number, 'unit_cost', 'Unit cost (${p.setting('currency')})', null, min: 0, decimals: true),
          SiteField(FieldType.select, 'supplier_id', 'Supplier', null, options: d['suppliers'], empty: 'Not set'),
          const SiteField(FieldType.text, 'invoice_no', 'Invoice number', null),
          SiteField(FieldType.date, 'movement_date', 'Delivery date', today(), required: true, max: today()),
        ],
        if (mode == 'out') ...[
          SiteField(FieldType.select, 'issued_to', 'Receiving employee', null, required: true, options: d['users']),
          SiteField(FieldType.select, 'department_id', 'Department', null, options: d['departments'], empty: 'Not set'),
          SiteField(FieldType.date, 'movement_date', 'Issue date', today(), required: true, max: today()),
        ],
        SiteField(FieldType.text, 'reference_no', const {'in': 'Purchase reference', 'out': 'Requisition number'}[mode] ?? 'Count sheet number', null),
        const SiteField(FieldType.textarea, 'reason', 'Reason', null, required: true, rows: 2),
      ], approval ? 'Submit for approval' : 'Save transaction'),
    ],
  );
}

SitePage purchasesPage(Site p) => SitePage(
      'Purchases and deliveries',
      actions: [if (p.can('stock.manage')) go('purchases/create', 'Record purchase', icon: 'plus-lg', look: ButtonLook.primary)],
      content: [
        listPanel(
          p,
          FilterBar(p, {'status': Filter('All statuses', p.labels('purchaseStatuses')), 'supplier_id': Filter('All suppliers', p.d['suppliers']), ...p.branchFilter}, dates: true, placeholder: 'Number, reference, supplier'),
          [const H('Purchase', sort: 'no'), const H('Supplier', sort: 'supplier'), 'Branch', const H('Ordered', sort: 'date'), 'Reference', num_('Value'), 'Status'],
          (rows) => [for (final x in rows) [Strong('purchases/${x.text('id')}', x['purchase_no']), x['supplier_name'], x['branch_name'], date(x['order_date']), x['reference_no'], p.money(x['total']), status(x['status'])]],
          empty('No purchases found', '', 'receipt'),
        ),
      ],
    );

SitePage purchaseFormPage(Site p) => SitePage('Record purchase', back: const [('/purchases', 'Purchases and deliveries')], content: [
      formPanel('POST /purchases', [
        SiteField(FieldType.select, 'supplier_id', 'Supplier', null, required: true, options: p.d['suppliers']),
        SiteField(FieldType.select, 'branch_id', 'Receiving branch', p.session.user['branch_id'], required: true, options: p.d['branches']),
        SiteField(FieldType.date, 'order_date', 'Order date', today(), required: true),
        const SiteField(FieldType.text, 'reference_no', 'Purchase order or invoice no.', null),
        const SiteField(FieldType.text, 'notes', 'Notes', null),
        SiteField(FieldType.lines, 'lines', 'Items', null, options: p.d['items'], hint: p.setting('currency')),
      ], 'Save purchase'),
    ]);

SitePage purchasePage(Site p) {
  final x = p.d.object('p');
  final id = x.text('id');
  final open = const ['ordered', 'partially_received'].contains(x['status']) && p.can('stock.manage');
  final lines = p.d.list('lines');
  final deliveries = p.d.list('deliveries');
  return SitePage(
    x.text('purchase_no'),
    back: const [('/purchases', 'Purchases and deliveries')],
    intro: status(x['status']),
    actions: [if (open && x['status'] == 'ordered') Post('POST /purchases/$id/cancel', 'Cancel purchase', look: ButtonLook.danger, confirm: 'Cancel this purchase?')],
    content: [
      panel(null, [
        body(facts({
          'Supplier': link(p.can('suppliers.manage', 'assets.view') ? 'suppliers/${x.text('supplier_id')}' : null, x['supplier_name']),
          'Receiving branch': x['branch_name'], 'Order date': date(x['order_date']), 'Reference': x['reference_no'], 'Value': p.money(x['total']), 'Recorded by': x['user_name'], 'Notes': x['notes'],
        })),
      ]),
      panel('Items', [
        SiteTable(['Item', num_('Unit cost'), num_('Ordered'), num_('Received')], [for (final l in lines) [sub(l['name'], l['item_code'], bold: true), p.money(l['unit_cost']), '${l.text('quantity')} ${l.text('unit')}', l['received_quantity']]]),
      ]),
      if (open)
        panel('Record delivery', [
          SiteForm('POST /purchases/$id/deliveries', [
            for (final l in lines)
              if (toNumber(l['quantity']) > toNumber(l['received_quantity']))
                SiteField(FieldType.number, 'received[${l.text('id')}]', 'Received now: ${l.text('name')}', plainNumber(toNumber(l['quantity']) - toNumber(l['received_quantity'])), min: 0, max: toNumber(l['quantity']) - toNumber(l['received_quantity'])),
            SiteField(FieldType.date, 'delivered_on', 'Delivery date', today(), required: true, max: today()),
            const SiteField(FieldType.text, 'delivery_note_no', 'Delivery note no.', null),
            const SiteField(FieldType.text, 'invoice_no', 'Invoice number', null),
            const SiteField(FieldType.text, 'notes', 'Notes', null),
          ], const [Submit('Record delivery')], foot: true),
        ]),
      panel('Deliveries', [
        if (deliveries.isEmpty)
          empty('No deliveries yet', '', 'truck')
        else
          SiteTable(['Delivery', 'Date', 'Delivery note', 'Invoice', num_('Units'), 'Received by', 'Notes'], [for (final y in deliveries) [boldText(y.text('delivery_no'), ''), date(y['delivered_on']), y['delivery_note_no'], y['invoice_no'], y['units'], y['full_name'], y['notes']]]),
      ]),
    ],
  );
}

// ---- Categories and suppliers

Widget _counts(Json c, String query) => stats([
      StatCard('Registered', c['registered'], 'pc-display', path: 'assets?$query'),
      StatCard('Available', c['available'], 'check2-circle', path: 'assets?$query&status=available', tone: 'good'),
      StatCard('Allocated', c['allocated'], 'person-badge', path: 'assets?$query&status=allocated'),
      StatCard('Under maintenance', c['under_maintenance'], 'tools', path: 'assets?$query&status=under_maintenance', tone: 'warn'),
      StatCard('Damaged', c['damaged'], 'exclamation-triangle', path: 'assets?$query&status=damaged', tone: 'bad'),
      StatCard('Disposed', c['disposed'], 'archive', path: 'assets?$query&status=disposed'),
    ]);

Widget _assets(Site p, String query) {
  final rows = p.d.list('assets');
  return panel('Assets', more: ('assets?$query', 'Show all'), [
    if (rows.isEmpty) empty('No active assets', '', 'pc-display') else SiteTable(['Asset', 'Asset ID', 'Branch', 'Purchased', num_('Cost'), 'Status'], [for (final a in rows) [Strong('assets/${a.text('id')}', a['name']), a['asset_code'], a['branch_name'], date(a['purchase_date']), p.money(a['purchase_cost']), status(a['status'])]]),
  ]);
}

SitePage categoryPage(Site p) {
  final c = p.d.object('c');
  final id = c.text('id');
  final manage = p.can('categories.manage');
  return SitePage(
    c.text('name'),
    back: [if (manage) const ('/categories', 'Categories')],
    actions: [if (manage) go('categories/edit/$id', 'Edit', icon: 'pencil', look: ButtonLook.primary)],
    intro: status(c.flag('is_active') ? 'active' : 'inactive'),
    content: [
      panel(null, [body(facts({'Category ID': id, 'Code': c['code'], 'Used for': usedFor[c['kind']], 'Stock items': c['item_count'], 'Created': date(c['created_at']), 'Description': c['description']}))]),
      if (p.can('assets.view') && c['kind'] != 'consumable') ...[_counts(p.d.object('counts'), 'category_id=$id'), _assets(p, 'category_id=$id')],
    ],
  );
}

SitePage supplierPage(Site p) {
  final s = p.d.object('s');
  final id = s.text('id');
  final manage = p.can('suppliers.manage');
  final purchases = p.d.list('purchases');
  return SitePage(
    s.text('name'),
    back: [if (manage) const ('/suppliers', 'Suppliers')],
    actions: [if (manage) go('suppliers/edit/$id', 'Edit', icon: 'pencil', look: ButtonLook.primary)],
    intro: status(s.flag('is_active') ? 'active' : 'inactive'),
    content: [
      panel(null, [body(facts({'Supplier ID': id, 'Contact person': s['contact_person'], 'Phone': s['phone'], 'E-mail': s['email'], 'Business registration no.': s['registration_no'], 'Address': s['address'], 'Description': s['description']}))]),
      if (p.can('assets.view')) ...[_counts(p.d.object('counts'), 'supplier_id=$id'), _assets(p, 'supplier_id=$id')],
      if (p.can('stock.view')) ...[
        panel('Purchases', more: ('purchases?supplier_id=$id', 'Show all'), [
          if (purchases.isEmpty) empty('No purchases recorded', '', 'receipt') else SiteTable(['Purchase', 'Order date', 'Branch', 'Reference', num_('Value'), 'Status'], [for (final x in purchases) [Strong('purchases/${x.text('id')}', x['purchase_no']), date(x['order_date']), x['branch_name'], x['reference_no'], p.money(x['total']), status(x['status'])]]),
        ]),
        panel('Latest stock received', [stockTransactions(p, p.d.list('receipts'))]),
      ],
    ],
  );
}
