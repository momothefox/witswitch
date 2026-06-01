'use strict';
'require dom';
'require poll';
'require rpc';
'require ui';
'require view';

var callPortStatus = rpc.declare({
	object: 'managed-switch',
	method: 'port_status'
});

var callPortList = rpc.declare({
	object: 'managed-switch',
	method: 'port_list'
});

var callVlanList = rpc.declare({
	object: 'managed-switch',
	method: 'vlan_list',
	params: ['bridge']
});

var callVlanSet = rpc.declare({
	object: 'managed-switch',
	method: 'vlan_set',
	reject: true
});

var callVlanDel = rpc.declare({
	object: 'managed-switch',
	method: 'vlan_del',
	reject: true
});

var callBridgesList = rpc.declare({
	object: 'managed-switch',
	method: 'bridges_list'
});

var callGetConfig = rpc.declare({
	object: 'managed-switch',
	method: 'get_config'
});

var callSetConfig = rpc.declare({
	object: 'managed-switch',
	method: 'set_config',
	reject: true
});

function vlanHasMembers(matrix, vid) {
	var modes = matrix.cells[vid] || {};
	for (var port in modes) {
		if (modes[port])
			return true;
	}
	return false;
}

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

function parseVlanMode(mode) {
	if (!mode)
		return '';
	if (mode.charAt(0) === 'u')
		return 'u';
	if (mode === 't')
		return 't';
	return '';
}

function buildMatrix(vlans, switchPorts) {
	var vids = [];
	var cells = {};
	var key, entry, port, mode;

	for (key in (vlans || {})) {
		entry = vlans[key];
		if (!entry || entry.vid == null)
			continue;
		vids.push(String(entry.vid));
		cells[String(entry.vid)] = {};
		for (port in (entry.ports || {})) {
			mode = parseVlanMode(entry.ports[port]);
			if (mode && switchPorts.indexOf(port) !== -1)
				cells[String(entry.vid)][port] = mode;
		}
	}

	vids.sort(function(a, b) { return Number(a) - Number(b); });
	switchPorts.forEach(function(port) {
		vids.forEach(function(vid) {
			if (!cells[vid][port])
				cells[vid][port] = '';
		});
	});

	return { vids: vids, cells: cells };
}

function sortSwitchPorts(ports) {
	var names = Object.keys(ports || {});
	names.sort(function(a, b) {
		if (a === 'wan')
			return -1;
		if (b === 'wan')
			return 1;
		return a.localeCompare(b, undefined, { numeric: true });
	});
	return names;
}

return view.extend({
	load: function() {
		return Promise.all([
			callGetConfig(),
			callPortStatus(),
			callPortList(),
			callBridgesList()
		]).then(function(data) {
			var bridge = (data[0] && data[0].bridge) || 'br-lan';
			var switchPorts = sortSwitchPorts(data[2].ports || {});

			return callVlanList(bridge).then(function(vlans) {
				var matrix = buildMatrix(vlans.vlans || {}, switchPorts);

				return {
					config: data[0] || {},
					ports: data[1].ports || {},
					switchPorts: switchPorts,
					bridges: data[3].bridges || {},
					vlans: vlans.vlans || {},
					matrix: matrix,
					origVids: matrix.vids.slice()
				};
			});
		});
	},

	renderPortRows: function(ports) {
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

		return rows;
	},

	renderPortTable: function(ports) {
		return E('table', { 'class': 'table', 'id': 'port-status-table' }, [
			E('tr', { 'class': 'tr table-titles' }, [
				E('th', { 'class': 'th' }, [_('Port')]),
				E('th', { 'class': 'th' }, [_('Label')]),
				E('th', { 'class': 'th' }, [_('Link')]),
				E('th', { 'class': 'th' }, [_('Speed')]),
				E('th', { 'class': 'th' }, [_('Duplex')]),
				E('th', { 'class': 'th' }, [_('RX')]),
				E('th', { 'class': 'th' }, [_('TX')])
			])
		].concat(this.renderPortRows(ports)));
	},

	renderVlanMatrix: function(data) {
		var self = this;
		var matrix = data.matrix;
		var switchPorts = data.switchPorts;
		var headerCells = [
			E('th', { 'class': 'th' }, [_('Port')])
		];

		matrix.vids.forEach(function(vid) {
			headerCells.push(E('th', { 'class': 'th' }, [
				E('span', {}, [ 'VLAN ' + vid + ' ' ]),
				E('button', {
					'class': 'btn cbi-button cbi-button-remove',
					'type': 'button',
					'title': _('Remove VLAN'),
					'click': ui.createHandlerFn(self, self.handleRemoveVlan, vid)
				}, [ '\u00d7' ])
			]));
		});

		var rows = [ E('tr', { 'class': 'tr table-titles' }, headerCells) ];

		switchPorts.forEach(function(port) {
			var cells = [ E('td', { 'class': 'td' }, [ E('strong', {}, [ port ]) ]) ];

			matrix.vids.forEach(function(vid) {
				var value = (matrix.cells[vid] && matrix.cells[vid][port]) || '';
				cells.push(E('td', { 'class': 'td' }, [
					E('select', {
						'class': 'vlan-cell',
						'data-vid': vid,
						'data-port': port
					}, [
						E('option', { value: '', selected: value === '' ? 'selected' : null }, [ '\u2014' ]),
						E('option', { value: 'u', selected: value === 'u' ? 'selected' : null }, [ _('Access') ]),
						E('option', { value: 't', selected: value === 't' ? 'selected' : null }, [ _('Trunk') ])
					])
				]));
			});

			rows.push(E('tr', { 'class': 'tr' }, cells));
		});

		if (!switchPorts.length)
			rows.push(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td', 'colspan': String(Math.max(matrix.vids.length + 1, 2)) },
					[_('No switch ports available for VLAN assignment')])
			]));

		return E('div', { 'id': 'vlan-matrix-wrap' }, [
			E('p', { 'class': 'cbi-section-desc' }, [
				_('Access = untagged (PVID). Trunk = tagged member. Assign at least one port per VLAN, then use Save & Apply.')
			]),
			E('table', { 'class': 'table', 'id': 'vlan-matrix' }, rows),
			E('div', { 'class': 'cbi-page-actions' }, [
				E('div', { 'class': 'left' }, [
					E('input', {
						'class': 'cbi-input-text',
						'id': 'new-vlan-id',
						'type': 'number',
						'min': '1',
						'max': '4094',
						'placeholder': _('VLAN ID')
					}),
					' ',
					E('button', {
						'class': 'btn cbi-button-action',
						'type': 'button',
						'click': ui.createHandlerFn(self, self.handleAddVlan)
					}, [ _('Add VLAN') ])
				])
			])
		]);
	},

	collectMatrixFromDom: function() {
		var matrix = this.data.matrix;
		var selects = document.querySelectorAll('#vlan-matrix select.vlan-cell');

		selects.forEach(function(sel) {
			var vid = sel.getAttribute('data-vid');
			var port = sel.getAttribute('data-port');
			if (!matrix.cells[vid])
				matrix.cells[vid] = {};
			matrix.cells[vid][port] = sel.value;
		});

		var mgmtInput = document.querySelector('#mgmt-vlan-input');
		if (mgmtInput)
			this.mgmtVlanInput = mgmtInput.value.trim();
	},

	handleAddVlan: function(ev) {
		ev.preventDefault();
		var self = this;
		var input = document.querySelector('#new-vlan-id');
		var vid = input ? String(input.value || '').trim() : '';
		var n = Number(vid);

		if (!vid || !/^\d+$/.test(vid) || n < 1 || n > 4094) {
			ui.addNotification(null, E('p', {}, _('Enter a valid VLAN ID (1–4094).')), 'danger');
			return;
		}

		if (this.data.matrix.vids.indexOf(vid) !== -1) {
			ui.addNotification(null, E('p', {}, _('VLAN %d already exists.').format(n)), 'warning');
			return;
		}

		this.collectMatrixFromDom();
		this.data.matrix.vids.push(vid);
		this.data.matrix.vids.sort(function(a, b) { return Number(a) - Number(b); });
		this.data.matrix.cells[vid] = {};
		this.data.switchPorts.forEach(function(port) {
			self.data.matrix.cells[vid][port] = '';
		});

		if (input)
			input.value = '';

		this.rerenderVlanMatrix();
	},

	handleRemoveVlan: function(ev, vid) {
		ev.preventDefault();
		ev.stopPropagation();

		var self = this;
		var bridge = this.data.config.bridge || 'br-lan';
		var wasOrig = this.data.origVids.indexOf(String(vid)) !== -1;

		var doRemove = function() {
			self.collectMatrixFromDom();
			self.data.matrix.vids = self.data.matrix.vids.filter(function(v) {
				return String(v) !== String(vid);
			});
			delete self.data.matrix.cells[vid];
			self.data.origVids = self.data.origVids.filter(function(v) {
				return String(v) !== String(vid);
			});
			self.rerenderVlanMatrix();
		};

		if (!wasOrig) {
			doRemove();
			return;
		}

		return new Promise(function(resolve, reject) {
			ui.showModal(_('Remove VLAN %s').format(vid), [
				E('p', {}, [_('Delete this VLAN from UCI and reload the network?')]),
				E('div', { 'class': 'right' }, [
					E('button', {
						'class': 'btn',
						'type': 'button',
						'click': function() {
							ui.hideModal();
							reject(new Error('cancelled'));
						}
					}, [ _('Cancel') ]),
					' ',
					E('button', {
						'class': 'btn cbi-button-action important',
						'type': 'button',
						'click': function() {
							ui.hideModal();
							resolve();
						}
					}, [ _('Delete') ])
				])
			]);
		}).then(function() {
			return callVlanDel({ bridge: bridge, vid: Number(vid) });
		}).then(function() {
			return self.waitForNetwork(1500);
		}).then(function() {
			return self.refreshMatrixFromServer();
		}).then(function() {
			ui.addNotification(null, E('p', {}, _('VLAN %s removed.').format(vid)), 'info');
		}).catch(function(err) {
			if (err && err.message === 'cancelled')
				return;
			ui.addNotification(null, E('p', {}, _('Failed to remove VLAN %s: %s').format(vid, err)), 'danger');
		});
	},

	rerenderVlanMatrix: function() {
		var wrap = document.querySelector('#vlan-matrix-wrap');
		if (!wrap)
			return;
		var parent = wrap.parentNode;
		var next = this.renderVlanMatrix(this.data);
		parent.replaceChild(next, wrap);
	},

	refreshMatrixFromServer: function() {
		var self = this;
		var bridge = this.data.config.bridge || 'br-lan';

		return Promise.all([
			callVlanList(bridge),
			callBridgesList()
		]).then(function(res) {
			self.data.vlans = res[0].vlans || {};
			self.data.bridges = res[1].bridges || {};
			self.data.matrix = buildMatrix(self.data.vlans, self.data.switchPorts);
			self.data.origVids = self.data.matrix.vids.slice();
			self.rerenderVlanMatrix();
		});
	},

	waitForNetwork: function(ms) {
		return new Promise(function(resolve) {
			window.setTimeout(resolve, ms || 2000);
		});
	},

	checkSafeApply: function() {
		var warnings = [];
		var matrix = this.data.matrix;
		var switchPorts = this.data.switchPorts;
		var bridge = this.data.config.bridge || 'br-lan';
		var vlanFiltering = !!(this.data.bridges[bridge] && this.data.bridges[bridge].vlan_filtering);
		var mgmt = this.mgmtVlanInput != null
			? this.mgmtVlanInput
			: (this.data.config.mgmt_vlan || '');
		var hasMembers = false;

		matrix.vids.forEach(function(vid) {
			var modes = matrix.cells[vid] || {};
			var hasAccess = false;
			var memberCount = 0;

			for (var port in modes) {
				if (!modes[port])
					continue;
				memberCount++;
				if (modes[port] === 'u')
					hasAccess = true;
			}

			if (memberCount) {
				hasMembers = true;
				if (!hasAccess)
					warnings.push(_('VLAN %s has no access port — clients need one untagged port per VLAN.').format(vid));
			}
		});

		if (hasMembers && !vlanFiltering)
			warnings.push(_('VLAN filtering will be enabled on %s. Incorrect assignments can disconnect this LuCI session; keep serial or alternate access ready.').format(bridge));

		if (mgmt && matrix.vids.indexOf(String(mgmt)) === -1 && this.data.origVids.indexOf(String(mgmt)) !== -1)
			warnings.push(_('The configured management VLAN %s is being removed.').format(mgmt));

		switchPorts.forEach(function(port) {
			var inAny = false;
			var hasAccess = false;

			matrix.vids.forEach(function(vid) {
				var mode = (matrix.cells[vid] || {})[port];
				if (mode) {
					inAny = true;
					if (mode === 'u')
						hasAccess = true;
				}
			});

			if (inAny && !hasAccess)
				warnings.push(_('Port %s participates only as trunk — it will not pass untagged traffic.').format(port));
		});

		return warnings;
	},

	confirmWarnings: function(warnings) {
		return new Promise(function(resolve, reject) {
			ui.showModal(_('Confirm VLAN changes'), [
				E('div', { 'class': 'alert-message warning' }, [
					E('p', {}, [_('Please review before applying:')])
				]),
				E('ul', {}, warnings.map(function(w) {
					return E('li', {}, [ w ]);
				})),
				E('div', { 'class': 'right' }, [
					E('button', {
						'class': 'btn',
						'click': function(ev) {
							ui.hideModal();
							reject(new Error('cancelled'));
						}
					}, [ _('Cancel') ]),
					' ',
					E('button', {
						'class': 'btn cbi-button-action important',
						'click': function(ev) {
							ui.hideModal();
							resolve();
						}
					}, [ _('Apply anyway') ])
				])
			]);
		});
	},

	saveSettings: function() {
		var bridge = this.data.config.bridge || 'br-lan';
		var mgmt = this.mgmtVlanInput != null
			? this.mgmtVlanInput
			: (this.data.config.mgmt_vlan || '');

		return callSetConfig({
			bridge: bridge,
			mgmt_vlan: mgmt ? Number(mgmt) : undefined
		});
	},

	saveVlans: function() {
		var self = this;
		var bridge = this.data.config.bridge || 'br-lan';
		var matrix = this.data.matrix;
		var chain = Promise.resolve();
		var ops = 0;

		function portModes(vid) {
			var tagged = [];
			var access = [];
			var modes = matrix.cells[vid] || {};

			for (var port in modes) {
				if (modes[port] === 't')
					tagged.push(port);
				else if (modes[port] === 'u')
					access.push(port);
			}
			return { tagged: tagged, access: access };
		}

		this.data.origVids.forEach(function(vid) {
			if (matrix.vids.indexOf(vid) === -1) {
				ops++;
				chain = chain.then(function(v) {
					return callVlanDel({ bridge: bridge, vid: Number(v) });
				}.bind(null, vid));
			}
		});

		matrix.vids.forEach(function(vid) {
			var pm = portModes(vid);

			if (!pm.tagged.length && !pm.access.length) {
				if (self.data.origVids.indexOf(vid) !== -1) {
					ops++;
					chain = chain.then(function(v) {
						return callVlanDel({ bridge: bridge, vid: Number(v) });
					}.bind(null, vid));
				}
				return;
			}

			ops++;
			chain = chain.then((function(v, tagged, access) {
				return function() {
					return callVlanSet({
						bridge: bridge,
						vid: Number(v),
						tagged_ports: tagged.join(' '),
						access_ports: access.join(' ')
					});
				};
			})(vid, pm.tagged, pm.access));
		});

		return chain.then(function() { return ops; });
	},

	performSave: function() {
		var self = this;

		self.collectMatrixFromDom();

		var empty = self.data.matrix.vids.filter(function(vid) {
			return !vlanHasMembers(self.data.matrix, vid);
		});

		if (empty.length === self.data.matrix.vids.length && self.data.matrix.vids.length) {
			ui.addNotification(null, E('p', {}, [
				_('Assign at least one port (Access or Trunk) for each VLAN before saving.')
			]), 'danger');
			return Promise.reject(new Error('validation'));
		}

		if (empty.length)
			ui.addNotification(null, E('p', {}, [
				_('Skipping VLAN(s) with no ports assigned: %s').format(empty.join(', '))
			]), 'warning');

		var warnings = self.checkSafeApply();
		var confirm = warnings.length
			? self.confirmWarnings(warnings)
			: Promise.resolve();

		return confirm.then(function() {
			return self.saveVlans();
		}).then(function(ops) {
			if (!ops) {
				ui.addNotification(null, E('p', {}, _('No VLAN changes to apply.')), 'warning');
				return Promise.reject(new Error('noop'));
			}
			return self.saveSettings();
		}).then(function() {
			return self.waitForNetwork(2000);
		}).then(function() {
			return self.refreshMatrixFromServer();
		}).then(function() {
			ui.addNotification(null, E('p', {}, _('VLAN configuration saved. Network reloaded.')), 'info');
		}).catch(function(err) {
			if (err && err.message === 'cancelled') {
				ui.addNotification(null, E('p', {}, _('Save cancelled.')), 'warning');
				return;
			}
			if (err && err.message === 'noop')
				return;
			ui.addNotification(null, E('p', {}, _('Save failed: %s').format(err)), 'danger');
			throw err;
		});
	},

	pollPortStatus: function() {
		var self = this;
		return callPortStatus().then(function(res) {
			var table = document.querySelector('#port-status-table');
			if (!table)
				return;

			var rows = self.renderPortRows(res.ports || {});
			while (table.rows.length > 1)
				table.deleteRow(1);

			rows.forEach(function(row) {
				table.appendChild(row);
			});
		});
	},

	render: function(data) {
		if (data.error)
			return E('div', { 'class': 'alert-message error' }, [ data.error ]);

		this.data = data;

		var bridge = data.config.bridge || 'br-lan';
		var bridgeInfo = data.bridges[bridge] || null;
		var platform = data.config.platform_label || data.config.target || '';
		var self = this;

		poll.add(this.pollPortStatus.bind(this), 5);

		return E('div', { 'class': 'cbi-map', 'id': 'managed-switch-map' }, [
			E('h2', {}, [_('Managed Switch')]),
			E('div', { 'class': 'cbi-section-desc' }, [
				_('Switch-admin view for DSA ports on MediaTek and Qualcomm IPQ targets.')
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
				E('h3', {}, [_('Settings')]),
				E('div', { 'class': 'cbi-section-node' }, [
					E('div', { 'class': 'cbi-value' }, [
						E('label', { 'class': 'cbi-value-title' }, [_('Bridge')]),
						E('div', { 'class': 'cbi-value-field' }, [ bridge ])
					]),
					E('div', { 'class': 'cbi-value' }, [
						E('label', { 'class': 'cbi-value-title' }, [_('Management VLAN')]),
						E('div', { 'class': 'cbi-value-field' }, [
							E('input', {
								'class': 'cbi-input-text',
								'id': 'mgmt-vlan-input',
								'type': 'number',
								'min': '1',
								'max': '4094',
								'placeholder': _('optional'),
								'value': data.config.mgmt_vlan || ''
							}),
							E('div', { 'class': 'cbi-value-description' }, [
								_('Used for lockout warnings only; does not move the router IP automatically.')
							])
						])
					]),
					E('p', {}, [
						_('VLAN filtering: '),
						bridgeInfo && bridgeInfo.vlan_filtering ?
							E('span', { 'class': 'label success' }, [_('enabled')]) :
							E('span', { 'class': 'label' }, [_('disabled')])
					])
				])
			]),

			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, [_('Port Status')]),
				E('div', { 'class': 'cbi-section-node' }, [
					this.renderPortTable(data.ports)
				])
			]),

			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, [_('VLAN Matrix')]),
				E('div', { 'class': 'cbi-section-node' }, [
					this.renderVlanMatrix(data)
				])
			])
		]);
	},

	handleSave: function(ev) {
		if (ev)
			ev.preventDefault();
		return this.performSave();
	},

	handleSaveApply: function(ev) {
		if (ev)
			ev.preventDefault();
		return this.performSave();
	},

	handleReset: null
});
