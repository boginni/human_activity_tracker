import 'package:activity_daemon/src/input/input_device_datasource.dart';
import 'package:test/test.dart';

void main() {
  const devicesList = '''
I: Bus=0019 Vendor=0000 Product=0001 Version=0000
N: Name="Power Button"
H: Handlers=kbd event0 
B: EV=3

I: Bus=0003 Vendor=046d Product=c52b Version=0111
N: Name="Logitech USB Receiver"
H: Handlers=sysrq kbd event3 leds 
B: EV=120013

I: Bus=0003 Vendor=046d Product=c52b Version=0111
N: Name="Logitech USB Receiver Mouse"
H: Handlers=mouse0 event6 
B: EV=17

I: Bus=0003 Vendor=046d Product=c52b Version=0111
N: Name="Logitech USB Receiver Consumer Control"
H: Handlers=kbd event7 
B: EV=1f
''';

  test(
    'given power buttons and media keys when parsing then only real keyboards and mice are returned',
    () {
      final devices = const InputDeviceDatasource().parseKeyboardsAndMice(
        devicesList,
      );

      expect(devices.map((device) => device.eventPath), [
        '/dev/input/event3',
        '/dev/input/event6',
      ]);
      expect(devices.first.name, 'Logitech USB Receiver');
    },
  );
}
