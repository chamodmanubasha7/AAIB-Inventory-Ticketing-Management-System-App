import '../filters.dart';
import '../form.dart';
import '../ui.dart';

SitePage requestsPage(Site p) => SitePage(
      'Equipment requests',
      actions: [if (p.can('requests.create')) go('requests/create', 'New request', icon: 'plus-lg', look: ButtonLook.primary)],
      content: [
        listPanel(
          p,
          FilterBar(p, {
            'status': Filter('All statuses', {'open': 'Waiting for a decision', ...p.labels('requestStatuses')}),
            if (p.can('requests.view', 'requests.approve')) ...{'mine': const Filter('Everyone', {'1': 'Only mine'}), ...p.branchFilter},
          }, dates: true, placeholder: 'Number, employee, equipment'),
          [const H('Request', sort: 'no'), 'Equipment', const H('Employee', sort: 'user'), num_('Quantity'), 'Branch', const H('Needed from', sort: 'needed'), 'Status'],
          (rows) => [
            for (final r in rows)
              [Strong('requests/${r.text('id')}', r['request_no'], date(r['created_at'])), sub(r['asset_name'] ?? 'Any ${r.text('category_name')}', r['asset_code']), r['user_name'], number(r['quantity']), r['branch_name'], date(r['needed_from']), status(r['status'])],
          ],
          empty('No requests found', '', 'hand-index-thumb'),
        ),
      ],
    );

SitePage requestFormPage(Site p) {
  final d = p.d;
  return SitePage('Request equipment', back: const [('/requests', 'Equipment requests')], intro: 'Nothing is reserved or taken from stock until the request is approved and issued.', content: [
    formPanel('POST /equipment-requests', [
      SiteField(FieldType.select, 'kind', 'What do you need?', _set(d['item']) ? 'stock' : 'asset', required: true, empty: '', options: const {'asset': 'Equipment that is returned later', 'stock': 'Consumable items'}),
      SiteField(FieldType.select, 'asset_id', 'Available equipment', d['asset'], options: d['assets'], empty: 'Any item of a category', hint: 'Equipment that is available in your branch.', when: 'kind=asset'),
      SiteField(FieldType.select, 'category_id', 'Category', null, options: d['categories'], hint: 'Only needed when you did not choose a specific item.', when: 'kind=asset'),
      SiteField(FieldType.date, 'expected_return', 'Expected return', null, min: today(), hint: 'Leave empty for permanent use.', when: 'kind=asset'),
      SiteField(FieldType.select, 'stock_item_id', 'Item', d['item'], required: true, options: d['items'], hint: 'Items in stock in your branch.', when: 'kind=stock'),
      const SiteField(FieldType.number, 'quantity', 'Quantity', null, required: true, min: 1, when: 'kind=stock'),
      SiteField(FieldType.date, 'needed_from', 'Needed from', today(), required: true, min: today()),
      const SiteField(FieldType.textarea, 'purpose', 'Reason', null, required: true),
    ], 'Submit request'),
  ]);
}

bool _set(Object? id) => !blank(id) && '$id' != '0';

SitePage requestPage(Site p) {
  final d = p.d;
  final r = d.object('r');
  final id = r.text('id');
  final own = r.integer('user_id') == p.session.userId;
  final decide = !own && p.can('requests.approve') && p.inScope(r['branch_id']) && p.isOne('requestUndecided', r['status']);
  final level = d['level'];
  final most = level == null ? 0.0 : [toNumber(level), toNumber(r['quantity'])].reduce((a, b) => a < b ? a : b);
  return SitePage(
    r.text('request_no'),
    back: const [('/requests', 'Equipment requests')],
    intro: status(r['status']),
    actions: [
      if (decide && r['status'] == 'submitted') Post('POST /equipment-requests/$id/start-review', 'Start review'),
      if (own && p.isOne('requestOpen', r['status'])) Post('POST /equipment-requests/$id/cancel', 'Cancel request', look: ButtonLook.danger, confirm: 'Cancel this request?'),
    ],
    content: [
      panel(null, [
        body(facts({
          'Employee': '${r.text('user_name')} (${r.text('employee_no')})', 'Branch': r['branch_name'], 'Equipment': blank(r['asset_name']) ? 'Any item' : '${r.text('asset_code')} – ${r.text('asset_name')}', 'Category': r['category_name'], 'Quantity': '${r.text('quantity')} ${r.text('unit')}'.trim(),
          if (level != null) 'In stock now': '$level ${r.text('unit')}',
          'Needed from': date(r['needed_from']),
          if (blank(r['stock_item_id'])) 'Expected return': blank(r['expected_return']) ? 'Permanent use' : date(r['expected_return']),
          'Submitted': dateTime(r['created_at']), 'Responsible officer': r['reviewer_name'], 'Decided on': dateTime(r['reviewed_at']), 'Comment': r['review_note'], 'Allocation': link(blank(r['allocation_id']) ? null : 'allocations/${r.text('allocation_id')}', r['allocation_no']),
        })),
        body(sub('Reason', prose(r['purpose']), bold: true), line: true),
      ]),
      if (decide) decision('/equipment-requests/$id', 'Decide on this request', 'The employee is notified.'),
      if (d['assets'] != null)
        panel('Issue equipment', [
          if (d.list('assets').isEmpty)
            empty('Nothing available to issue', 'No available item of “${r.text('category_name')}” is kept in ${r.text('branch_name')}. Transfer one there first.', 'pc-display')
          else
            SiteForm('POST /allocations', [
              SiteField(FieldType.select, 'asset_id', 'Asset', r['asset_id'], required: true, options: d['assets']),
              SiteField(FieldType.date, 'expected_return', 'Expected return', r['expected_return'], min: today()),
              SiteField(FieldType.select, 'department_id', 'For department', null, options: d['departments'], empty: 'Personal use'),
              const SiteField(FieldType.textarea, 'notes', 'Handover notes', null, rows: 2, placeholder: 'Accessories handed over, remarks'),
            ], const [Submit('Issue equipment')], hidden: {'request_id': id}, foot: true),
        ]),
      if (d.flag('issueStock'))
        panel('Issue from stock', [
          if (toNumber(level) <= 0)
            empty('Out of stock', 'Receive or transfer stock to ${r.text('branch_name')} first.', 'box-seam')
          else
            SiteForm('POST /allocations', [
              SiteField(FieldType.number, 'quantity', 'Quantity', plainNumber(most), required: true, min: 1, max: most, hint: '${r.text('quantity')} approved, $level in stock. The request is closed after this issue.'),
              SiteField(FieldType.select, 'department_id', 'For department', null, options: d['departments'], empty: 'Personal use'),
              const SiteField(FieldType.textarea, 'notes', 'Handover notes', null, rows: 2),
            ], const [Submit('Issue items')], hidden: {'request_id': id, 'kind': 'stock'}, foot: true),
        ]),
    ],
  );
}

bool _late(Json a) => a['status'] == 'active' && !blank(a['expected_return']) && a.text('expected_return').compareTo(today()) < 0;

SitePage allocationsPage(Site p) {
  final all = p.can('allocations.view', 'allocations.manage');
  return SitePage(
    all ? 'Asset allocations' : 'My equipment',
    actions: [if (p.can('allocations.manage')) go('allocations/create', 'Issue equipment', icon: 'plus-lg', look: ButtonLook.primary)],
    content: [
      ViewTabs(p.f.text('view'), const {'': 'All', 'current': 'In use', 'history': 'History'}),
      listPanel(
        p,
        FilterBar(p, {
          'status': const Filter('All statuses', {'active': 'Active', 'overdue': 'Overdue', 'returned': 'Returned', 'issued': 'Issued (consumables)'}),
          if (all) ...{'mine': const Filter('Everyone', {'1': 'Only mine'}), ...p.branchFilter},
        }, dates: true, placeholder: 'Number, asset, employee'),
        const [H('Allocation', sort: 'no'), H('Asset', sort: 'asset'), H('Employee', sort: 'user'), 'Branch', H('Issued', sort: 'issued'), H('Expected return', sort: 'due'), 'Status'],
        (rows) => [
          for (final a in rows)
            [Strong('allocations/${a.text('id')}', a['allocation_no']), sub(a['asset_name'], '${a.text('asset_code')}${blank(a['stock_item_id']) ? '' : ', ${number(a['quantity'])} ${a.text('unit')}'}'), sub(a['user_name'], a['for_department']), a['branch_name'], date(a['issued_at']), date(a['expected_return']), status(_late(a) ? 'overdue' : a['status'])],
        ],
        empty('No allocations found', '', 'person-check'),
      ),
    ],
  );
}

SitePage allocationFormPage(Site p) {
  final d = p.d;
  final stock = d.list('items').isNotEmpty;
  final asset = stock ? 'kind=asset' : null;
  return SitePage('Issue equipment', back: const [('/allocations', 'Asset allocations')], intro: 'For an approved request, open the request and issue the equipment there.', content: [
    formPanel('POST /allocations', [
      if (stock) ...[
        const SiteField(FieldType.select, 'kind', 'Type', 'asset', required: true, empty: '', options: {'asset': 'Tracked asset, returned later', 'stock': 'Consumable stock item'}),
        SiteField(FieldType.select, 'stock_item_id', 'Item', null, required: true, options: d['items'], when: 'kind=stock'),
        const SiteField(FieldType.number, 'quantity', 'Quantity', null, required: true, min: 1, when: 'kind=stock'),
        SiteField(FieldType.select, 'branch_id', 'From stock of', p.session.user['branch_id'], required: true, options: d['branches'], when: 'kind=stock'),
      ],
      SiteField(FieldType.select, 'asset_id', 'Asset', d['asset'], required: true, options: d['assets'], when: asset),
      SiteField(FieldType.date, 'expected_return', 'Expected return', null, min: today(), hint: 'Leave empty for permanent use.', when: asset),
      SiteField(FieldType.select, 'user_id', 'Receiving employee', null, required: true, options: d['users'], hint: 'Must belong to the branch that keeps the equipment.'),
      SiteField(FieldType.select, 'department_id', 'For department', null, options: d['departments'], empty: 'Personal use', hint: 'When a department uses it, the employee signs for the department.'),
      const SiteField(FieldType.textarea, 'notes', 'Handover notes', null, rows: 2),
    ], 'Issue equipment'),
  ]);
}

SitePage allocationPage(Site p) {
  final a = p.d.object('a');
  final id = a.text('id');
  final returns = p.d.list('returns');
  final item = !blank(a['stock_item_id']);
  final mayReturn = a['status'] == 'active' && !returns.any((r) => p.isOne('returnOpen', r['status'])) && (a.integer('user_id') == p.session.userId || p.can('allocations.manage'));
  final path = item ? (p.can('stock.view') ? 'stock/items/${a.text('stock_item_id')}' : null) : (p.can('assets.view') ? 'assets/${a.text('asset_id')}' : null);
  return SitePage(
    a.text('allocation_no'),
    back: const [('/allocations', 'Allocations')],
    intro: status(a['status']),
    actions: [if (a['status'] == 'active' && p.can('tickets.create')) go('tickets/create?asset=${a.text('asset_id')}', 'Report problem', icon: 'ticket-detailed')],
    content: [
      panel(null, [
        body(facts({
          item ? 'Item' : 'Asset': link(path, '${a.text('asset_code')} – ${a.text('asset_name')}'), 'Quantity': '${a.text('quantity')} ${a.text('unit')}'.trim(), 'Received by': '${a.text('user_name')} (${a.text('employee_no')})', 'For department': a['for_department'] ?? 'Personal use', 'Branch': a['branch_name'], 'Issued': dateTime(a['issued_at']), 'Issued by': a['issuer_name'],
          if (item) 'Stock transaction': link(p.can('stock.view') ? 'stock/transactions/${a.text('stock_transaction_id')}' : null, a['transaction_no']) else ...{'Condition when issued': label(a['condition_out']), 'Expected return': blank(a['expected_return']) ? 'Permanent use' : date(a['expected_return']), 'Returned': dateTime(a['returned_at'])},
          'Request': link(blank(a['request_id']) ? null : 'requests/${a.text('request_id')}', a['request_no']), 'Handover notes': a['notes'],
        })),
      ]),
      if (mayReturn)
        panel('Return this equipment', [
          SiteForm('POST /returns', [
            SiteField(FieldType.date, 'return_date', 'Return date', today(), required: true, min: a.text('issued_at').split(' ').first, max: today()),
            const SiteField(FieldType.textarea, 'reason', 'Reason', null, required: true, rows: 2, hint: 'An inventory officer inspects the equipment before the return is complete.'),
          ], const [Submit('Submit return')], hidden: {'allocation_id': id}),
        ]),
      if (returns.isNotEmpty)
        panel('Returns', [
          SiteTable(const ['Return', 'Requested', 'Status', 'Condition', 'Notes'], [for (final r in returns) [Strong('returns/${r.text('id')}', r['return_no']), dateTime(r['created_at']), status(r['status']), label(r['condition_in']), r['inspection_notes']]]),
        ]),
    ],
  );
}

SitePage returnsPage(Site p) => SitePage(
      'Asset returns',
      intro: 'To return equipment, open its allocation.',
      actions: [go('allocations?status=active', 'Active allocations')],
      content: [
        listPanel(
          p,
          FilterBar(p, {'status': Filter('All statuses', {'open': 'Waiting for inspection', ...p.labels('returnStatuses')}), if (p.can('allocations.view', 'allocations.manage')) ...p.branchFilter}, dates: true, placeholder: 'Number, asset, employee'),
          const [H('Return', sort: 'no'), H('Asset', sort: 'asset'), H('Employee', sort: 'user'), 'Branch', H('Return date', sort: 'date'), 'Condition', 'Status'],
          (rows) => [for (final r in rows) [Strong('returns/${r.text('id')}', r['return_no']), sub(r['asset_name'], r['asset_code']), r['user_name'], r['branch_name'], date(r['return_date']), label(r['condition_in']), status(r['status'])]],
          empty('No returns found', '', 'arrow-return-left'),
        ),
      ],
    );

SitePage returnPage(Site p) {
  final r = p.d.object('r');
  return SitePage(r.text('return_no'), back: const [('/returns', 'Asset returns')], intro: status(r['status']), content: [
    panel(null, [
      body(facts({
        'Asset': link(p.can('assets.view') ? 'assets/${r.text('asset_id')}' : null, '${r.text('asset_code')} – ${r.text('asset_name')}'), 'Employee': r['user_name'], 'Branch': r['branch_name'], 'Allocation': link('allocations/${r.text('allocation_id')}', r['allocation_no']), 'Issued': date(r['issued_at']), 'Condition when issued': label(r['condition_out']), 'Return date': date(r['return_date']), 'Requested': dateTime(r['created_at']), 'Reason': r['reason'],
        'Inspected by': r['inspector_name'], 'Inspected on': dateTime(r['inspected_at']), 'Condition when returned': label(r['condition_in']), 'Resulting asset status': status(r['resulting_status']), 'Damage': r['damage_description'], 'Inspection notes': r['inspection_notes'],
      })),
    ]),
    if (p.isOne('returnOpen', r['status']) && p.can('allocations.manage') && p.inScope(r['branch_id']))
      panel('Inspection', [
        SiteForm('POST /returns/${r.text('id')}/inspect', [
          SiteField(FieldType.select, 'condition_in', 'Condition', null, options: p.labels('assetConditions')),
          SiteField(FieldType.select, 'resulting_status', 'Asset status after the return', 'available', empty: '', options: labelsOf(const ['available', 'damaged', 'lost'])),
          SiteField(FieldType.textarea, 'damage_description', 'Damage', r['damage_description'], rows: 2, maxLength: 1000, hint: 'Required when the equipment is damaged or unserviceable.'),
          const SiteField(FieldType.textarea, 'notes', 'Inspection notes', null, rows: 2, maxLength: 500, hint: 'Required when you reject the return or ask for a further inspection.'),
          const SiteField(FieldType.checkbox, 'maintenance', 'Request maintenance when the asset is damaged', false),
        ], const [
          Submit('Approve return', name: 'decision', value: 'approve'),
          Submit('Request further inspection', look: ButtonLook.plain, name: 'decision', value: 'inspect'),
          Submit('Reject return', look: ButtonLook.danger, name: 'decision', value: 'reject'),
        ], foot: true),
      ]),
  ]);
}

SitePage transfersPage(Site p) => SitePage(
      'Branch transfers',
      actions: [if (p.can('transfers.manage')) go('transfers/create', 'New transfer', icon: 'plus-lg', look: ButtonLook.primary)],
      content: [
        ViewTabs(p.f.text('view'), const {'': 'All', 'current': 'Open', 'history': 'History'}),
        listPanel(
          p,
          FilterBar(p, {'status': Filter('All statuses', p.labels('transferStatuses')), ...p.branchFilter}, dates: true, placeholder: 'Number or asset'),
          const [H('Transfer', sort: 'no'), H('Asset or item', sort: 'asset'), 'From', 'To', H('Requested', sort: 'date'), 'Status'],
          (rows) => [for (final t in rows) [Strong('transfers/${t.text('id')}', t['transfer_no']), sub(t['asset_name'], '${t.text('asset_code')}${blank(t['stock_item_id']) ? '' : ', ${number(t['quantity'])} ${t.text('unit')}'}'), t['from_name'], t['to_name'], date(t['created_at']), status(t['status'])]],
          empty('No transfers found', '', 'arrow-left-right'),
        ),
      ],
    );

SitePage transferFormPage(Site p) {
  final d = p.d;
  return SitePage('New transfer', back: const [('/transfers', 'Branch transfers')], intro: 'Allocated assets and assets under maintenance cannot be transferred.', content: [
    formPanel('POST /transfers', [
      SiteField(FieldType.select, 'kind', 'What is transferred?', _set(d['item']) ? 'stock' : 'asset', required: true, empty: '', options: const {'asset': 'A tracked asset', 'stock': 'A quantity of a stock item'}),
      SiteField(FieldType.select, 'asset_id', 'Asset', d['asset'], required: true, options: d['assets'], hint: 'It is sent by the branch that keeps it.', when: 'kind=asset'),
      SiteField(FieldType.select, 'stock_item_id', 'Item', d['item'], required: true, options: d['items'], when: 'kind=stock'),
      const SiteField(FieldType.number, 'quantity', 'Quantity', null, required: true, min: 1, when: 'kind=stock'),
      SiteField(FieldType.select, 'from_branch_id', 'Sending branch', p.session.user['branch_id'], required: true, options: d['branches'], when: 'kind=stock'),
      SiteField(FieldType.select, 'to_branch_id', 'Receiving branch', null, required: true, options: d['branches']),
      SiteField(FieldType.select, 'to_department_id', 'Receiving department', null, options: d['departments'], empty: 'None'),
      const SiteField(FieldType.textarea, 'reason', 'Reason', null, required: true, rows: 2),
    ], 'Request transfer'),
  ]);
}

SitePage transferPage(Site p) {
  final t = p.d.object('t');
  final id = t.text('id');
  final item = !blank(t['stock_item_id']);
  final what = item ? '${t.text('quantity')} ${t.text('unit')} of ${t.text('asset_name')}' : t.text('asset_code');
  final source = p.inScope(t['from_branch_id']);
  final path = item ? (p.can('stock.view') ? 'stock/items/${t.text('stock_item_id')}' : null) : (p.can('assets.view') ? 'assets/${t.text('asset_id')}' : null);
  return SitePage(
    t.text('transfer_no'),
    back: const [('/transfers', 'Branch transfers')],
    intro: status(t['status']),
    actions: [
      if (t['status'] == 'requested' && source && p.can('transfers.manage', 'transfers.approve', 'transfers.branch')) Post('POST /transfers/$id/review', 'Confirm review', look: ButtonLook.primary, confirm: 'Confirm that $what can be sent from ${t.text('from_name')}?'),
      if (const ['requested', 'under_review', 'approved'].contains(t['status']) && p.can('transfers.manage') && t.integer('requested_by') == p.session.userId) Post('POST /transfers/$id/cancel', 'Cancel transfer', look: ButtonLook.danger, confirm: 'Cancel this transfer?'),
    ],
    content: [
      panel(null, [
        body(facts({item ? 'Item' : 'Asset': link(path, '${t.text('asset_code')} – ${t.text('asset_name')}'), 'Quantity': '${t.text('quantity')} ${t.text('unit')}'.trim(), 'From': t['from_name'], 'To': t['to_name'], 'Receiving department': t['department_name'], 'Reason': t['reason']})),
      ]),
      if (t['status'] == 'under_review' && p.can('transfers.approve') && source) decision('/transfers/$id', 'Decide on this transfer', 'After approval the sending branch can dispatch it.'),
      if (t['status'] == 'approved' && p.can('transfers.manage') && source)
        panel('Dispatch', [
          SiteForm('POST /transfers/$id/dispatch', [SiteField(FieldType.text, 'note', 'Vehicle, courier or waybill', null, maxLength: 500, hint: item ? 'The quantity leaves the stock of the sending branch now.' : null)], const [Submit('Record dispatch')], confirm: 'Record that $what left ${t.text('from_name')}?'),
        ]),
      if (t['status'] == 'dispatched' && p.can('transfers.manage', 'transfers.branch') && p.inScope(t['to_branch_id']))
        panel('Receive', [
          SiteForm('POST /transfers/$id/receive', const [SiteField(FieldType.text, 'note', 'Condition on arrival, remarks', null, maxLength: 500)], const [Submit('Confirm arrival')], confirm: 'Confirm that $what arrived at ${t.text('to_name')}?'),
        ]),
      panel('Progress', [
        body(timeline([
          for (final (name, at, who, note) in [
            ('Requested', 'created_at', 'requester_name', t['reason']),
            ('Reviewed by the sending branch', 'reviewed_at', 'reviewer_name', null),
            (t['status'] == 'rejected' ? 'Rejected' : 'Approved', 'approved_at', 'approver_name', t['decision_note']),
            ('Dispatched', 'dispatched_at', 'dispatcher_name', t['dispatch_note']),
            ('Received', 'received_at', 'receiver_name', t['receipt_note']),
          ])
            if (!blank(t[at])) (sub(name, note, bold: true), '${t.textOrNull(who) ?? '–'}, ${dateTime(t[at])}'),
          if (t['status'] == 'cancelled') (sub('Cancelled', null, bold: true), '${t.text('requester_name')}, ${dateTime(t['updated_at'])}'),
        ])),
      ]),
    ],
  );
}
