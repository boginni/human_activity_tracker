import 'package:dbus/dbus.dart';

import '../tracking/tracking_switch.dart';

final class StatusNotifierItemObject extends DBusObject {
  StatusNotifierItemObject({
    required this.trackingSwitch,
    required this.menuPath,
  }) : super(DBusObjectPath('/StatusNotifierItem'));

  static const String _interfaceName = 'org.kde.StatusNotifierItem';
  static const String _title = 'Human Activity Tracker';

  final TrackingSwitch trackingSwitch;
  final DBusObjectPath menuPath;

  Future<void> notifyIconChanged() async {
    await emitSignal(_interfaceName, 'NewIcon');
    await emitSignal(_interfaceName, 'NewToolTip');
  }

  Map<String, DBusValue> get _properties {
    final isPaused = trackingSwitch.isPaused;
    final iconName = isPaused
        ? 'media-playback-pause-symbolic'
        : 'media-record-symbolic';
    final statusDescription = isPaused
        ? 'Tracking paused'
        : 'Collecting activity';

    return {
      'Category': const DBusString('ApplicationStatus'),
      'Id': const DBusString('human-activity-tracker'),
      'Title': const DBusString(_title),
      'Status': const DBusString('Active'),
      'IconName': DBusString(iconName),
      'IconThemePath': const DBusString(''),
      'ToolTip': DBusStruct([
        DBusString(iconName),
        DBusArray(DBusSignature('(iiay)')),
        const DBusString(_title),
        DBusString(statusDescription),
      ]),
      'ItemIsMenu': const DBusBoolean(true),
      'Menu': menuPath,
    };
  }

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall methodCall) async {
    final isKnownMethod = const {
      'Activate',
      'SecondaryActivate',
      'ContextMenu',
      'Scroll',
    }.contains(methodCall.name);

    if (methodCall.interface != _interfaceName || !isKnownMethod) {
      return DBusMethodErrorResponse.unknownMethod();
    }

    return DBusMethodSuccessResponse();
  }

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async {
    final value = _properties[name];
    if (interface != _interfaceName || value == null) {
      return DBusMethodErrorResponse.unknownProperty();
    }

    return DBusGetPropertyResponse(value);
  }

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async {
    if (interface != _interfaceName) return DBusGetAllPropertiesResponse({});

    return DBusGetAllPropertiesResponse(_properties);
  }

  @override
  List<DBusIntrospectInterface> introspect() {
    DBusIntrospectArgument inArgument(String type, String name) =>
        DBusIntrospectArgument(
          DBusSignature(type),
          DBusArgumentDirection.in_,
          name: name,
        );
    DBusIntrospectProperty readOnly(String name, String type) =>
        DBusIntrospectProperty(
          name,
          DBusSignature(type),
          access: DBusPropertyAccess.read,
        );

    return [
      DBusIntrospectInterface(
        _interfaceName,
        methods: [
          DBusIntrospectMethod(
            'Activate',
            args: [inArgument('i', 'x'), inArgument('i', 'y')],
          ),
          DBusIntrospectMethod(
            'SecondaryActivate',
            args: [inArgument('i', 'x'), inArgument('i', 'y')],
          ),
          DBusIntrospectMethod(
            'ContextMenu',
            args: [inArgument('i', 'x'), inArgument('i', 'y')],
          ),
          DBusIntrospectMethod(
            'Scroll',
            args: [inArgument('i', 'delta'), inArgument('s', 'orientation')],
          ),
        ],
        signals: [
          DBusIntrospectSignal('NewIcon'),
          DBusIntrospectSignal('NewToolTip'),
          DBusIntrospectSignal(
            'NewStatus',
            args: [
              DBusIntrospectArgument(
                DBusSignature('s'),
                DBusArgumentDirection.out,
                name: 'status',
              ),
            ],
          ),
        ],
        properties: [
          readOnly('Category', 's'),
          readOnly('Id', 's'),
          readOnly('Title', 's'),
          readOnly('Status', 's'),
          readOnly('IconName', 's'),
          readOnly('IconThemePath', 's'),
          readOnly('ToolTip', '(sa(iiay)ss)'),
          readOnly('ItemIsMenu', 'b'),
          readOnly('Menu', 'o'),
        ],
      ),
    ];
  }
}
