import 'package:dbus/dbus.dart';

import '../tracking/tracking_store.dart';

final class TrayMenuObject extends DBusObject {
  TrayMenuObject({required this.trackingStore, required this.onQuitClicked})
    : super(DBusObjectPath('/MenuBar'));

  static const String _interfaceName = 'com.canonical.dbusmenu';
  static const int _rootId = 0;
  static const int _statusItemId = 1;
  static const int _separatorId = 2;
  static const int _togglePausedItemId = 3;
  static const int _quitItemId = 4;
  static const List<int> _rootChildIds = [
    _statusItemId,
    _separatorId,
    _togglePausedItemId,
    _quitItemId,
  ];

  final TrackingStore trackingStore;
  final void Function() onQuitClicked;
  int _layoutRevision = 1;

  Future<void> notifyLayoutChanged() async {
    _layoutRevision++;
    await emitSignal(_interfaceName, 'LayoutUpdated', [
      DBusUint32(_layoutRevision),
      const DBusInt32(_rootId),
    ]);
  }

  Map<String, DBusValue> _itemProperties(int id) {
    final isPaused = trackingStore.isPaused;

    return switch (id) {
      _rootId => {'children-display': const DBusString('submenu')},
      _statusItemId => {
        'label': DBusString(
          isPaused ? 'Tracking paused' : 'Collecting activity',
        ),
        'enabled': const DBusBoolean(false),
      },
      _separatorId => {'type': const DBusString('separator')},
      _togglePausedItemId => {
        'label': DBusString(isPaused ? 'Resume tracking' : 'Pause tracking'),
      },
      _quitItemId => {'label': const DBusString('Quit')},
      _ => {},
    };
  }

  DBusStruct _layoutItem(int id) {
    final childIds = id == _rootId ? _rootChildIds : const <int>[];

    return DBusStruct([
      DBusInt32(id),
      DBusDict.stringVariant(_itemProperties(id)),
      DBusArray.variant(childIds.map(_layoutItem)),
    ]);
  }

  void _handleEvent(int id, String eventId) {
    if (eventId != 'clicked') return;

    switch (id) {
      case _togglePausedItemId:
        trackingStore.togglePaused();
      case _quitItemId:
        onQuitClicked();
    }
  }

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall methodCall) async {
    if (methodCall.interface != _interfaceName) {
      return DBusMethodErrorResponse.unknownInterface();
    }

    final arguments = methodCall.values;

    switch (methodCall.name) {
      case 'GetLayout':
        final parentId = arguments[0].asInt32();

        return DBusMethodSuccessResponse([
          DBusUint32(_layoutRevision),
          _layoutItem(parentId),
        ]);
      case 'GetGroupProperties':
        final ids = (arguments[0] as DBusArray).mapInt32();

        return DBusMethodSuccessResponse([
          DBusArray(DBusSignature('(ia{sv})'), [
            for (final id in ids)
              DBusStruct([
                DBusInt32(id),
                DBusDict.stringVariant(_itemProperties(id)),
              ]),
          ]),
        ]);
      case 'GetProperty':
        final value = _itemProperties(
          arguments[0].asInt32(),
        )[arguments[1].asString()];

        if (value == null) return DBusMethodErrorResponse.invalidArgs();
        return DBusMethodSuccessResponse([DBusVariant(value)]);
      case 'Event':
        _handleEvent(arguments[0].asInt32(), arguments[1].asString());
        return DBusMethodSuccessResponse();
      case 'EventGroup':
        for (final event in (arguments[0] as DBusArray).children) {
          final [id, eventId, _, _] = (event as DBusStruct).children;

          _handleEvent(id.asInt32(), eventId.asString());
        }

        return DBusMethodSuccessResponse([DBusArray.int32([])]);
      case 'AboutToShow':
        return DBusMethodSuccessResponse([const DBusBoolean(false)]);
      case 'AboutToShowGroup':
        return DBusMethodSuccessResponse([
          DBusArray.int32([]),
          DBusArray.int32([]),
        ]);
      default:
        return DBusMethodErrorResponse.unknownMethod();
    }
  }

  Map<String, DBusValue> get _menuProperties => {
    'Version': const DBusUint32(3),
    'TextDirection': const DBusString('ltr'),
    'Status': const DBusString('normal'),
    'IconThemePath': DBusArray.string([]),
  };

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async {
    final value = _menuProperties[name];

    if (interface != _interfaceName || value == null) {
      return DBusMethodErrorResponse.unknownProperty();
    }

    return DBusGetPropertyResponse(value);
  }

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async {
    if (interface != _interfaceName) return DBusGetAllPropertiesResponse({});

    return DBusGetAllPropertiesResponse(_menuProperties);
  }

  @override
  List<DBusIntrospectInterface> introspect() {
    DBusIntrospectArgument inArgument(String type, String name) =>
        DBusIntrospectArgument(
          DBusSignature(type),
          DBusArgumentDirection.in_,
          name: name,
        );
    DBusIntrospectArgument outArgument(String type, String name) =>
        DBusIntrospectArgument(
          DBusSignature(type),
          DBusArgumentDirection.out,
          name: name,
        );

    return [
      DBusIntrospectInterface(
        _interfaceName,
        methods: [
          DBusIntrospectMethod(
            'GetLayout',
            args: [
              inArgument('i', 'parentId'),
              inArgument('i', 'recursionDepth'),
              inArgument('as', 'propertyNames'),
              outArgument('u', 'revision'),
              outArgument('(ia{sv}av)', 'layout'),
            ],
          ),
          DBusIntrospectMethod(
            'GetGroupProperties',
            args: [
              inArgument('ai', 'ids'),
              inArgument('as', 'propertyNames'),
              outArgument('a(ia{sv})', 'properties'),
            ],
          ),
          DBusIntrospectMethod(
            'GetProperty',
            args: [
              inArgument('i', 'id'),
              inArgument('s', 'name'),
              outArgument('v', 'value'),
            ],
          ),
          DBusIntrospectMethod(
            'Event',
            args: [
              inArgument('i', 'id'),
              inArgument('s', 'eventId'),
              inArgument('v', 'data'),
              inArgument('u', 'timestamp'),
            ],
          ),
          DBusIntrospectMethod(
            'EventGroup',
            args: [
              inArgument('a(isvu)', 'events'),
              outArgument('ai', 'idErrors'),
            ],
          ),
          DBusIntrospectMethod(
            'AboutToShow',
            args: [
              inArgument('i', 'id'),
              outArgument('b', 'needUpdate'),
            ],
          ),
          DBusIntrospectMethod(
            'AboutToShowGroup',
            args: [
              inArgument('ai', 'ids'),
              outArgument('ai', 'updatesNeeded'),
              outArgument('ai', 'idErrors'),
            ],
          ),
        ],
        signals: [
          DBusIntrospectSignal(
            'LayoutUpdated',
            args: [
              outArgument('u', 'revision'),
              outArgument('i', 'parent'),
            ],
          ),
        ],
        properties: [
          DBusIntrospectProperty(
            'Version',
            DBusSignature('u'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'TextDirection',
            DBusSignature('s'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'Status',
            DBusSignature('s'),
            access: DBusPropertyAccess.read,
          ),
          DBusIntrospectProperty(
            'IconThemePath',
            DBusSignature('as'),
            access: DBusPropertyAccess.read,
          ),
        ],
      ),
    ];
  }
}
