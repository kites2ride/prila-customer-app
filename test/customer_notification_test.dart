import 'package:flutter_test/flutter_test.dart';
import 'package:customer/features/push/customer_notification_service.dart';

void main() {
  group('deep links', () {
    test('ride, rate and chat links open the ride screens', () {
      expect(customerRouteFromData({'deepLink': 'prila://ride/abc123'}), '/ride/abc123');
      expect(customerRouteFromData({'deepLink': 'prila://ride/abc123/rate'}), '/ride/abc123/rate');
      expect(customerRouteFromData({'deepLink': 'prila://ride/abc123/chat'}), '/ride/abc123/chat');
    });

    test('wallet / offers / home go to Home', () {
      expect(customerRouteFromData({'deepLink': 'prila://wallet'}), '/home');
      expect(customerRouteFromData({'deepLink': 'prila://offers'}), '/home');
      expect(customerRouteFromData({'deepLink': 'prila://home'}), '/home');
    });

    test('falls back to the ride id, then to the inbox', () {
      expect(customerRouteFromData({'type': 'RIDE_ARRIVED', 'rideId': 'r9'}), '/ride/r9');
      expect(customerRouteFromData({'type': 'CHAT_MESSAGE', 'rideId': 'r9'}), '/ride/r9/chat');
      expect(customerRouteFromData({'type': 'CAMPAIGN'}), isNull);
      expect(customerRouteFromData({}), isNull);
    });
  });

  group('channels', () {
    test('events map to the right channel', () {
      expect(customerChannelFor('CHAT_MESSAGE'), CustomerChannels.chat);
      expect(customerChannelFor('WALLET_CREDIT'), CustomerChannels.offers);
      expect(customerChannelFor('CAMPAIGN'), CustomerChannels.offers);
      expect(customerChannelFor('SOS_CONFIRMED'), CustomerChannels.safety);
      expect(customerChannelFor('RIDE_ETA_UPDATE'), CustomerChannels.liveTrip);
      expect(customerChannelFor('RIDE_ASSIGNED'), CustomerChannels.rideUpdates);
    });
  });

  group('foreground suppression', () {
    test('a chat message is not bannered while that ride chat is open', () {
      expect(shouldSuppressForeground(type: 'CHAT_MESSAGE', rideId: 'r1', currentPath: '/ride/r1/chat'), isTrue);
    });

    test('routine status banners are hidden while on that ride screen', () {
      expect(shouldSuppressForeground(type: 'RIDE_ASSIGNED', rideId: 'r1', currentPath: '/ride/r1'), isTrue);
      expect(shouldSuppressForeground(type: 'RIDE_STARTED', rideId: 'r1', currentPath: '/ride/r1'), isTrue);
    });

    test('chat and arrived still show; other screens / rides are not suppressed', () {
      expect(shouldSuppressForeground(type: 'CHAT_MESSAGE', rideId: 'r1', currentPath: '/ride/r1'), isFalse);
      expect(shouldSuppressForeground(type: 'RIDE_ARRIVED', rideId: 'r1', currentPath: '/ride/r1'), isFalse);
      expect(shouldSuppressForeground(type: 'CHAT_MESSAGE', rideId: 'r2', currentPath: '/ride/r1/chat'), isFalse);
      expect(shouldSuppressForeground(type: 'RIDE_ASSIGNED', rideId: 'r1', currentPath: '/home'), isFalse);
      expect(shouldSuppressForeground(type: 'RIDE_ASSIGNED', rideId: 'r1', currentPath: '/ride/r2'), isFalse);
      expect(shouldSuppressForeground(type: 'RIDE_ASSIGNED', rideId: null, currentPath: '/ride/r1'), isFalse);
    });
  });
}
