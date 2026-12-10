/* @ds-bundle: {"format":4,"namespace":"RentStack","components":[{"name":"Button"},{"name":"StatusChip"},{"name":"AmountText"},{"name":"BillCard"},{"name":"ConfirmRow"},{"name":"ReceiptCard"},{"name":"UnitGrid"},{"name":"PhoneField"},{"name":"ClaimSheet"},{"name":"SyncBanner"}]} */
(function () {
  var React = window.React;
  var h = React.createElement;
  var BN = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  function cx() {
    var out = [];
    for (var i = 0; i < arguments.length; i++) { if (arguments[i]) out.push(arguments[i]); }
    return out.join(' ');
  }

  function toBangla(s) {
    return String(s).replace(/[0-9]/g, function (d) { return BN[Number(d)]; });
  }

  /* Lakh grouping: 125000 -> 1,25,000. Input in poisha (integer). */
  function formatTaka(poisha, digits) {
    var neg = poisha < 0;
    var abs = Math.abs(Math.round(poisha));
    var taka = Math.floor(abs / 100);
    var paisa = abs % 100;
    var s = String(taka);
    var last3 = s.slice(-3);
    var rest = s.slice(0, -3);
    if (rest) { rest = rest.replace(/\B(?=(\d{2})+(?!\d))/g, ','); last3 = ',' + last3; }
    var out = rest + last3 + (paisa ? '.' + String(paisa).padStart(2, '0') : '');
    if (digits === 'bangla') out = toBangla(out);
    return { text: '৳ ' + out, negative: neg };
  }

  var ICONS = {
    check: 'M9 16.2 4.8 12l-1.4 1.4L9 19 21 7l-1.4-1.4z',
    clock: 'M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm0 18a8 8 0 1 1 0-16 8 8 0 0 1 0 16zm.5-13H11v6l5.2 3.2.8-1.3-4.5-2.7z',
    alert: 'M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm1 15h-2v-2h2zm0-4h-2V7h2z',
    hourglass: 'M6 2v6l4 4-4 4v6h12v-6l-4-4 4-4V2zm10 14.5V20H8v-3.5l4-4zm-4-5-4-4V4h8v3.5z',
    cross: 'M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm5 13.6L15.6 17 12 13.4 8.4 17 7 15.6 10.6 12 7 8.4 8.4 7 12 10.6 15.6 7 17 8.4 13.4 12z',
    info: 'M11 7h2v2h-2zm0 4h2v6h-2zm1-9a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm0 18a8 8 0 1 1 0-16 8 8 0 0 1 0 16z',
    upload: 'M19.4 10A7.5 7.5 0 0 0 5.4 8 6 6 0 0 0 6 20h13a5 5 0 0 0 .4-10zM14 13v4h-4v-4H7l5-5 5 5z',
    minus: 'M5 11h14v2H5z'
  };

  function Icon(props) {
    return h('svg', { className: cx('rs-icon', props.className), viewBox: '0 0 24 24', width: props.size || 18, height: props.size || 18, 'aria-hidden': 'true', focusable: 'false' },
      h('path', { d: ICONS[props.name] || ICONS.info, fill: 'currentColor' }));
  }

  var STATUS = {
    paid: { tone: 'paid', icon: 'check', en: 'Paid', bn: 'পরিশোধিত' },
    confirmed: { tone: 'paid', icon: 'check', en: 'Confirmed', bn: 'নিশ্চিত' },
    due: { tone: 'due', icon: 'clock', en: 'Due', bn: 'পরিশোধযোগ্য' },
    partial: { tone: 'due', icon: 'clock', en: 'Partly paid', bn: 'আংশিক পরিশোধিত' },
    waiting: { tone: 'due', icon: 'hourglass', en: 'Waiting for owner', bn: 'মালিকের নিশ্চিতকরণের অপেক্ষায়' },
    overdue: { tone: 'overdue', icon: 'alert', en: 'Overdue', bn: 'বকেয়া' },
    notmatched: { tone: 'overdue', icon: 'cross', en: 'Not matched', bn: 'মেলেনি' },
    vacant: { tone: 'neutral', icon: 'minus', en: 'Vacant', bn: 'খালি' },
    info: { tone: 'info', icon: 'info', en: 'Notice', bn: 'নোটিশ' }
  };

  function Button(props) {
    var variant = props.variant || 'quiet';
    var rest = {};
    for (var k in props) { if (['variant', 'block', 'className', 'children'].indexOf(k) < 0) rest[k] = props[k]; }
    rest.className = cx('rs-btn', 'rs-btn-' + variant, props.block && 'rs-btn-block', props.className);
    rest.type = props.type || 'button';
    return h('button', rest, props.children);
  }

  function StatusChip(props) {
    var s = STATUS[props.status] || STATUS.info;
    var lang = props.lang || 'en';
    var label = props.children || s[lang];
    return h('span', { className: cx('rs-chip', 'rs-tone-' + s.tone, lang === 'bn' && 'rs-bn') },
      h(Icon, { name: s.icon, size: 16 }), h('span', null, label), props.detail ? h('span', { className: 'rs-chip-detail' }, '· ' + props.detail) : null);
  }

  function AmountText(props) {
    var f = formatTaka(props.value || 0, props.digits);
    var size = props.size || 'body';
    var text = f.negative ? (props.lang === 'bn' ? 'অগ্রিম ' : 'Advance ') + f.text : f.text;
    return h('span', { className: cx('rs-amount', 'rs-amount-' + size, f.negative && 'rs-amount-advance', props.digits === 'bangla' && 'rs-bn') }, text);
  }

  function BillCard(props) {
    var lang = props.lang || 'en';
    return h('article', { className: cx('rs-card', 'rs-bill', lang === 'bn' && 'rs-bn') },
      h('div', { className: 'rs-bill-main' },
        h('div', { className: 'rs-bill-head' },
          h('span', { className: 'rs-bill-unit' }, props.unit),
          props.tenant ? h('span', { className: 'rs-muted' }, props.tenant) : null),
        h('div', { className: 'rs-muted rs-small' }, props.period),
        h('div', { className: 'rs-bill-status' }, h(StatusChip, { status: props.status, lang: lang, detail: props.statusDetail }))),
      h('div', { className: 'rs-bill-amount' }, h(AmountText, { value: props.amount, size: 'title', digits: props.digits, lang: lang })));
  }

  function ConfirmRow(props) {
    return h('div', { className: 'rs-card rs-confirm' },
      h('div', { className: 'rs-confirm-top' },
        h('div', null,
          h('div', { className: 'rs-bill-unit' }, props.unit + ' · ' + props.tenant),
          h('div', { className: 'rs-muted rs-small' }, props.channel + ' · TrxID ' + props.trxId + ' · ' + props.time)),
        h(AmountText, { value: props.amount, size: 'title' })),
      props.billAmount != null && props.billAmount !== props.amount
        ? h('div', { className: 'rs-note rs-tone-due' }, h(Icon, { name: 'clock', size: 16 }), h('span', null, 'Bill is ', formatTaka(props.billAmount).text, '. This will leave ', formatTaka(props.billAmount - props.amount).text, ' due.'))
        : null,
      h('div', { className: 'rs-confirm-actions' },
        h(Button, { variant: 'quiet' }, "Doesn't match"),
        h(Button, { variant: 'primary' }, 'Confirm payment')));
  }

  function ReceiptCard(props) {
    var rows = [['Receipt no.', props.number], ['Paid on', props.paidOn], ['Channel', props.channel], ['TrxID', props.trxId]];
    return h('article', { className: 'rs-card rs-receipt' },
      h('div', { className: 'rs-receipt-head' },
        h('div', null, h('div', { className: 'rs-bill-unit' }, 'Receipt · ' + props.unit), h('div', { className: 'rs-muted rs-small' }, props.building)),
        h(StatusChip, { status: 'confirmed' })),
      h('div', { className: 'rs-receipt-amount' }, h(AmountText, { value: props.amount, size: 'hero' })),
      h('dl', { className: 'rs-receipt-rows' }, rows.map(function (r) {
        return h('div', { key: r[0], className: 'rs-receipt-row' }, h('dt', { className: 'rs-muted' }, r[0]), h('dd', null, r[1]));
      })),
      h('div', { className: 'rs-receipt-foot' }, h('span', { className: 'rs-muted' }, 'Remaining balance'), h(AmountText, { value: props.remaining || 0 })));
  }

  function UnitGrid(props) {
    var lang = props.lang || 'en';
    return h('div', { className: cx('rs-grid', lang === 'bn' && 'rs-bn'), role: 'list', 'aria-label': props.label || 'Units by floor' },
      (props.floors || []).map(function (f) {
        return h('div', { key: f.label, className: 'rs-grid-floor', role: 'listitem' },
          h('div', { className: 'rs-grid-label' }, f.label),
          h('div', { className: 'rs-grid-units' }, f.units.map(function (u) {
            var s = STATUS[u.status] || STATUS.vacant;
            return h('button', { key: u.code, type: 'button', className: cx('rs-tile', 'rs-tone-' + s.tone), 'aria-label': u.code + ', ' + s[lang] },
              h('span', { className: 'rs-tile-code' }, u.code),
              h('span', { className: 'rs-tile-status' }, h(Icon, { name: s.icon, size: 14 }), s[lang]));
          })));
      }));
  }

  function PhoneField(props) {
    var id = props.id || 'rs-phone';
    return h('div', { className: 'rs-field' },
      h('label', { className: 'rs-label', htmlFor: id }, props.label || 'Mobile number'),
      h('div', { className: cx('rs-phone', props.error && 'rs-invalid') },
        h('span', { className: 'rs-phone-prefix' }, '+880'),
        h('input', { id: id, className: 'rs-input-bare', type: 'tel', inputMode: 'numeric', placeholder: '1XXX-XXXXXX', defaultValue: props.value, 'aria-invalid': props.error ? 'true' : 'false', 'aria-describedby': id + '-help' })),
      h('div', { id: id + '-help', className: props.error ? 'rs-help rs-error' : 'rs-help' },
        props.error ? h(Icon, { name: 'alert', size: 16 }) : null,
        props.error || props.help || 'We send a 6-digit code by SMS.'));
  }

  function ClaimSheet(props) {
    var channels = props.channels || ['bKash', 'Nagad', 'Rocket', 'Bank', 'Cash'];
    var selected = props.selected || channels[0];
    return h('section', { className: 'rs-sheet', 'aria-label': 'I have paid' },
      h('div', { className: 'rs-sheet-grip', 'aria-hidden': 'true' }),
      h('h2', { className: 'rs-sheet-title' }, "I've paid"),
      h('p', { className: 'rs-muted rs-small' }, 'Tell the owner how you paid. Your receipt comes after they confirm.'),
      h('div', { className: 'rs-label' }, 'Paid with'),
      h('div', { className: 'rs-segment', role: 'radiogroup' }, channels.map(function (c) {
        return h('button', { key: c, type: 'button', role: 'radio', 'aria-checked': c === selected ? 'true' : 'false', className: cx('rs-seg', c === selected && 'rs-seg-on') }, c);
      })),
      h('div', { className: 'rs-field' },
        h('label', { className: 'rs-label', htmlFor: 'rs-trx' }, 'Transaction ID (TrxID)'),
        h('input', { id: 'rs-trx', className: 'rs-input', defaultValue: props.trxId || '', placeholder: 'e.g. BFK7Q2M9XA', autoCapitalize: 'characters' }),
        h('div', { className: 'rs-help' }, 'Find it in the confirmation SMS from your bank or wallet.')),
      h('div', { className: 'rs-field' },
        h('label', { className: 'rs-label', htmlFor: 'rs-amt' }, 'Amount paid'),
        h('div', { className: 'rs-phone' }, h('span', { className: 'rs-phone-prefix' }, '৳'),
          h('input', { id: 'rs-amt', className: 'rs-input-bare rs-tnum', inputMode: 'numeric', defaultValue: formatTaka(props.amount || 0).text.replace('৳ ', '') }))),
      h(Button, { variant: 'primary', block: true }, 'Submit claim'));
  }

  function SyncBanner(props) {
    var state = props.state || 'offline';
    var n = props.count || 0;
    var map = {
      offline: { tone: 'info', icon: 'upload', text: 'Offline · ' + n + ' action' + (n === 1 ? '' : 's') + ' will sync' },
      failed: { tone: 'overdue', icon: 'alert', text: n + ' action' + (n === 1 ? '' : 's') + " didn't sync" },
      synced: { tone: 'paid', icon: 'check', text: 'All changes saved' }
    };
    var m = map[state];
    return h('div', { className: cx('rs-banner', 'rs-tone-' + m.tone), role: 'status' },
      h(Icon, { name: m.icon }), h('span', { className: 'rs-banner-text' }, m.text),
      state === 'failed' ? h(Button, { variant: 'text' }, 'Retry') : (props.last ? h('span', { className: 'rs-small' }, props.last) : null));
  }

  var api = { Button: Button, StatusChip: StatusChip, AmountText: AmountText, BillCard: BillCard, ConfirmRow: ConfirmRow, ReceiptCard: ReceiptCard, UnitGrid: UnitGrid, PhoneField: PhoneField, ClaimSheet: ClaimSheet, SyncBanner: SyncBanner, formatTaka: formatTaka };
  window.RentStack = window.RentStack || {};
  Object.assign(window.RentStack, api);
})();
