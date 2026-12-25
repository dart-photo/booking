import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/app/router.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

void main() {
  test('a malformed splash `from` goes home instead of throwing', () {
    for (final from in ['::', 'http://[::1']) {
      expect(
        computeRedirect(
          signedIn: true,
          profileLoaded: true,
          needsRole: false,
          location: '/splash',
          from: from,
        ),
        '/home',
        reason: from,
      );
    }
  });
  test('signed out users go to /login except on auth routes', () {
    expect(
      computeRedirect(
        signedIn: false,
        profileLoaded: true,
        needsRole: false,
        location: '/home',
      ),
      '/login',
    );
    expect(
      computeRedirect(
        signedIn: false,
        profileLoaded: true,
        needsRole: false,
        location: '/login',
      ),
      isNull,
    );
    expect(
      computeRedirect(
        signedIn: false,
        profileLoaded: true,
        needsRole: false,
        location: '/register',
      ),
      isNull,
    );
  });
  test('signed in without role goes to onboarding', () {
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: true,
        needsRole: true,
        location: '/home',
      ),
      '/onboarding/role',
    );
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: true,
        needsRole: true,
        location: '/onboarding/role',
      ),
      isNull,
    );
  });
  test('signed in with role leaves auth and onboarding routes', () {
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: true,
        needsRole: false,
        location: '/login',
      ),
      '/home',
    );
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: true,
        needsRole: false,
        location: '/onboarding/role',
      ),
      '/home',
    );
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: true,
        needsRole: false,
        location: '/bookings',
      ),
      isNull,
    );
  });
  test('while the profile is loading nothing redirects', () {
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: false,
        needsRole: false,
        location: '/splash',
      ),
      isNull,
    );
  });
  test('while auth is restoring, park on splash and remember the target', () {
    expect(
      computeRedirect(
        authLoading: true,
        signedIn: false,
        profileLoaded: false,
        needsRole: false,
        location: '/bookings',
      ),
      '/splash?from=%2Fbookings',
    );
    expect(
      computeRedirect(
        authLoading: true,
        signedIn: false,
        profileLoaded: false,
        needsRole: false,
        location: '/splash',
      ),
      isNull,
    );
  });
  test('signed in but profile still loading also waits on splash', () {
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: false,
        needsRole: false,
        location: '/home',
      ),
      '/splash?from=%2Fhome',
    );
  });
  test('splash resumes the remembered target once the session is known', () {
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: true,
        needsRole: false,
        location: '/splash',
        from: '/bookings',
      ),
      '/bookings',
    );
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: true,
        needsRole: false,
        location: '/splash',
      ),
      '/home',
    );
    expect(
      computeRedirect(
        signedIn: false,
        profileLoaded: true,
        needsRole: false,
        location: '/splash',
        from: '/bookings',
      ),
      '/login',
    );
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: true,
        needsRole: true,
        location: '/splash',
        from: '/bookings',
      ),
      '/onboarding/role',
    );
  });
  test('profile load error goes to the session error screen', () {
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: false,
        profileError: true,
        needsRole: false,
        location: '/login',
      ),
      '/session-error',
    );
    expect(
      computeRedirect(
        signedIn: true,
        profileLoaded: false,
        profileError: true,
        needsRole: false,
        location: '/session-error',
      ),
      isNull,
    );
  });

  test('photographer-only routes send everyone else home', () {
    expect(photographerOnlyRedirect(UserRole.photographer), isNull);
    expect(photographerOnlyRedirect(UserRole.customer), '/home');
    expect(photographerOnlyRedirect(null), '/home');
  });

  test('/instant is for customers while Chụp ngay is on', () {
    expect(
      instantCustomerRedirect(enabled: true, role: UserRole.customer),
      isNull,
    );
    expect(
      instantCustomerRedirect(enabled: false, role: UserRole.customer),
      '/home',
    );
    expect(
      instantCustomerRedirect(enabled: true, role: UserRole.photographer),
      '/home',
    );
    // Profile still loading: a cold-start deep link or push keeps its
    // destination (the app-level redirect parks it on /splash meanwhile).
    expect(instantCustomerRedirect(enabled: true), isNull);
    expect(instantCustomerRedirect(enabled: false), '/home');
  });

  test('the viewpoint map is open while the slice is on', () {
    expect(viewpointMapRedirect(enabled: true, spotId: 's1'), isNull);
    expect(viewpointMapRedirect(enabled: false, spotId: 's1'), '/spots/s1');
    expect(viewpointMapRedirect(enabled: false, spotId: 'a b'), '/spots/a%20b');
  });

  test('internal routes send a customer home', () {
    for (final adminOnly in [false, true]) {
      expect(
        internalRedirect(const StaffAccess.none(), adminOnly: adminOnly),
        '/home',
      );
    }
    // Still loading: the router asks again when the role arrives.
    expect(internalRedirect(null), isNull);
  });

  test('the review route sends a creator to /internal/viewpoints', () {
    const creator = StaffAccess.staff(CollectorRole.creator);
    expect(internalRedirect(creator, adminOnly: true), '/internal/viewpoints');
    expect(
      internalRedirect(
        const StaffAccess.staff(CollectorRole.admin),
        adminOnly: true,
      ),
      isNull,
    );
  });
}
