'use strict';
'require dom';
'require rpc';
'require ui';
'require view';

var callPortStatus = rpc.declare({
	object: 'managed-switch',
	method: 'port_status'
});

var callVlanList = rpc.declare({
	object: 'managed-switch',
	method: 'vlan_list',
	params: ['bridge']
});

var callBridgesList = rpc.declare({
	object: 'managed-switch',
	method: 'bridges_list'
});

var callGetConfig = rpc.declare({
	object: 'managed-switch',
	method: 'get_config'
});

function formatBytes(n) {
	n = Number(n) || 0;
	if (n < 1024)
		return n + ' B';
	if (n < 1048576)
		return (n / 1024).toFixed(1) + ' KiB';
	return (n / 1048576).toFixed(1) + ' MiB';
}

function formatSpeed(speed) {
	speed = String(speed);
	if (speed === '-1' || speed === 'unknown')
		return _('Unknown');
	return speed + ' Mbps';
}

function renderError(msg) {
	return E('div', { 'class': 'alert-message error' }, msg);
}

function renderPortTable(ports) {
	var rows = [];

	for (var name in (ports || {})) {
		var p = ports[name];
		rows.push(E('tr', { 'class': 'tr' }, [
			E('td', { 'class': 'td' }, [ name ]),
			E('td', { 'class': 'td' }, [ p.label || '\u2014' ]),
			E('td', { 'class': 'td' }, [
				E('span', {
					'class': p.link ? 'label success' : 'label'
				}, [ p.link ? _('Up') : _('Down') ])
			]),
			E('td', { 'class': 'td' }, [ formatSpeed(p.speed) ]),
			E('td', { 'class': 'td' }, [ p.duplex || '\u2014' ]),
			E('td', { 'class': 'td' }, [ formatBytes(p.rx_bytes) ]),
			E('td', { 'class': 'td' }, [ formatBytes(p.tx_bytes) ])
		]));
	}

	if (!rows.length)
		rows.push(E('tr', { 'class': 'tr' }, [
			E('td', { 'class': 'td', 'colspan': '7' }, [_('No DSA switch ports detected')])
		]));

	return E('table', { 'class': 'table' }, [
		E('tr', { 'class': 'tr table-titles' }, [
			E('th', { 'class': 'th' }, [_('Port')]),
			E('th', { 'class': 'th' }, [_('Label')]),
			E('th', { 'class': 'th' }, [_('Link')]),
			E('th', { 'class': 'th' }, [_('Speed')]),
			E('th', { 'class': 'th' }, [_('Duplex')]),
			E('th', { 'class': 'th' }, [_('RX')]),
			E('th', { 'class': 'th' }, [_('TX')])
		])
	].concat(rows));
}

function renderVlanTable(vlans) {
	var rows = [];
	var key, entry, port, mode;

	for (key in (vlans || {})) {
		entry = vlans[key];
		for (port in (entry.ports || {})) {
			mode = entry.ports[port];
			rows.push(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td' }, [ String(entry.vid) ]),
				E('td', { 'class': 'td' }, [ entry.device ]),
				E('td', { 'class': 'td' }, [ port ]),
				E('td', { 'class': 'td' }, [ mode ])
			]));
		}

		if (!entry.ports || !Object.keys(entry.ports).length)
			rows.push(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td' }, [ String(entry.vid) ]),
				E('td', { 'class': 'td' }, [ entry.device ]),
				E('td', { 'class': 'td', 'colspan': '2' }, [_('No member ports')])
			]));
	}

	if (!rows.length)
		rows.push(E('tr', { 'class': 'tr' }, [
			E('td', { 'class': 'td', 'colspan': '4' }, [_('No bridge-vlan entries in UCI')])
		]));

	return E('table', { 'class': 'table' }, [
		E('tr', { 'class': 'tr table-titles' }, [
			E('th', { 'class': 'th' }, [_('VLAN ID')]),
			E('th', { 'class': 'th' }, [_('Bridge')]),
			E('th', { 'class': 'th' }, [_('Port')]),
			E('th', { 'class': 'th' }, [_('Mode')])
		])
	].concat(rows));
}

return view.extend({
	load: function() {
		return Promise.all([
			callGetConfig(),
			callPortStatus(),
			callBridgesList()
		]).then(function(data) {
			var bridge = (data[0] && data[0].bridge) || 'br-lan';
			return callVlanList(bridge).then(function(vlans) {
				return {
					config: data[0] || {},
					ports: data[1].ports || {},
					bridges: data[2].bridges || {},
					vlans: vlans.vlans || {}
				};
			});
		});
	},

	render: function(data) {
		if (data.error)
			return renderError(data.error);

		var bridge = data.config.bridge || 'br-lan';
		var bridgeInfo = data.bridges[bridge] || null;
		var platform = data.config.platform_label || data.config.target || '';

		return E('div', { 'class': 'cbi-map' }, [
			E('h2', {}, [_('Managed Switch')]),
			E('div', { 'class': 'cbi-section-desc' }, [
				_('Switch-admin view for DSA ports on MediaTek and Qualcomm IPQ targets. ')
			]),

			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, [_('Platform')]),
				E('div', { 'class': 'cbi-section-node' }, [
					E('p', {}, [
						E('strong', {}, [_('Detected:')]), ' ',
						platform || _('Unknown'),
						data.config.switch_family ? (' (' + data.config.switch_family + ')') : ''
					]),
					data.config.target_supported === false ?
						E('p', { 'class': 'alert-message warning' }, [
							_('This target may not be a supported MT/IPQ DSA platform.')
						]) : ''
				])
			]),

			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, [_('Bridge')]),
				E('div', { 'class': 'cbi-section-node' }, [
					E('p', {}, [
						E('strong', {}, [_('Active bridge:')]), ' ', bridge,
						bridgeInfo ? (' \u2014 VLAN filtering: ' +
							(bridgeInfo.vlan_filtering ? _('enabled') : _('disabled'))) : ''
					])
				])
			]),

			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, [_('Port Status')]),
				E('div', { 'class': 'cbi-section-node' }, [
					renderPortTable(data.ports)
				])
			]),

			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, [_('VLAN Table (UCI)')]),
				E('div', { 'class': 'cbi-section-node' }, [
					renderVlanTable(data.vlans)
				])
			]),

			E('div', { 'class': 'cbi-section' }, [
				E('p', { 'class': 'cbi-section-desc' }, [
					_('VLAN editing UI and safe-apply warnings are planned for the next milestone. ')
				])
			])
		]);
	},

	handleSave: null,
	handleSaveApply: null,
	handleReset: null
});
