import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('vi')];

  /// App name (owner, 2026-12-01). The full line is DartNow: bắt, chụp ngay; the home-screen label is the name alone.
  ///
  /// In vi, this message translates to:
  /// **'DartNow'**
  String get appName;

  /// Short line that goes with the app name.
  ///
  /// In vi, this message translates to:
  /// **'Bắt, chụp ngay'**
  String get appTagline;

  /// Brand slogan: DartNow — đặt nhanh, chụp ngay, trả ảnh cấp tốc.
  ///
  /// In vi, this message translates to:
  /// **'Đặt nhanh, chụp ngay, trả ảnh cấp tốc.'**
  String get appSlogan;

  /// No description provided for @loadingLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải'**
  String get loadingLabel;

  /// No description provided for @tabBadgeCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} mục mới'**
  String tabBadgeCount(int count);

  /// No description provided for @tabHome.
  ///
  /// In vi, this message translates to:
  /// **'Trang chủ'**
  String get tabHome;

  /// No description provided for @tabExplore.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá'**
  String get tabExplore;

  /// No description provided for @tabFind.
  ///
  /// In vi, this message translates to:
  /// **'Tìm thợ ảnh'**
  String get tabFind;

  /// No description provided for @tabCreate.
  ///
  /// In vi, this message translates to:
  /// **'Đăng bài'**
  String get tabCreate;

  /// No description provided for @tabBookings.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch'**
  String get tabBookings;

  /// No description provided for @tabWork.
  ///
  /// In vi, this message translates to:
  /// **'Công việc'**
  String get tabWork;

  /// No description provided for @tabProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ'**
  String get tabProfile;

  /// No description provided for @loginTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get loginTitle;

  /// No description provided for @registerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tài khoản'**
  String get registerTitle;

  /// No description provided for @emailLabel.
  ///
  /// In vi, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get passwordLabel;

  /// No description provided for @passwordConfirmLabel.
  ///
  /// In vi, this message translates to:
  /// **'Nhập lại mật khẩu'**
  String get passwordConfirmLabel;

  /// No description provided for @displayNameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên hiển thị'**
  String get displayNameLabel;

  /// No description provided for @loginButton.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get loginButton;

  /// No description provided for @loginHeadlineLead.
  ///
  /// In vi, this message translates to:
  /// **'DartNow'**
  String get loginHeadlineLead;

  /// No description provided for @loginHeadlineAccent.
  ///
  /// In vi, this message translates to:
  /// **'bắt, chụp ngay'**
  String get loginHeadlineAccent;

  /// No description provided for @loginTagline.
  ///
  /// In vi, this message translates to:
  /// **'Đặt nhanh, chụp ngay, trả ảnh cấp tốc.'**
  String get loginTagline;

  /// No description provided for @loginWelcome.
  ///
  /// In vi, this message translates to:
  /// **'Chào bạn!'**
  String get loginWelcome;

  /// No description provided for @loginWelcomeBody.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập để tiếp tục'**
  String get loginWelcomeBody;

  /// No description provided for @socialGoogle.
  ///
  /// In vi, this message translates to:
  /// **'Google'**
  String get socialGoogle;

  /// No description provided for @socialFacebook.
  ///
  /// In vi, this message translates to:
  /// **'Facebook'**
  String get socialFacebook;

  /// No description provided for @loginOrDivider.
  ///
  /// In vi, this message translates to:
  /// **'hoặc'**
  String get loginOrDivider;

  /// No description provided for @noAccountPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tài khoản?'**
  String get noAccountPrompt;

  /// No description provided for @registerLink.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký'**
  String get registerLink;

  /// No description provided for @showPassword.
  ///
  /// In vi, this message translates to:
  /// **'Hiện mật khẩu'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn mật khẩu'**
  String get hidePassword;

  /// No description provided for @registerButton.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký'**
  String get registerButton;

  /// No description provided for @continueWithGoogle.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục với Google'**
  String get continueWithGoogle;

  /// No description provided for @continueWithFacebook.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục với Facebook'**
  String get continueWithFacebook;

  /// No description provided for @authContinueWithApple.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục với Apple'**
  String get authContinueWithApple;

  /// No description provided for @haveAccountPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Đã có tài khoản?'**
  String get haveAccountPrompt;

  /// No description provided for @registerHeadlineLead.
  ///
  /// In vi, this message translates to:
  /// **'Tham gia'**
  String get registerHeadlineLead;

  /// No description provided for @registerHeadlineAccent.
  ///
  /// In vi, this message translates to:
  /// **'cộng đồng ảnh'**
  String get registerHeadlineAccent;

  /// No description provided for @registerTagline.
  ///
  /// In vi, this message translates to:
  /// **'Kết nối thợ ảnh, lưu giữ khoảnh khắc.'**
  String get registerTagline;

  /// No description provided for @registerWelcomeBody.
  ///
  /// In vi, this message translates to:
  /// **'Điền vài thông tin để bắt đầu'**
  String get registerWelcomeBody;

  /// No description provided for @signOut.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất'**
  String get signOut;

  /// No description provided for @errorEmailInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Email không hợp lệ.'**
  String get errorEmailInvalid;

  /// No description provided for @errorPasswordShort.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu cần ít nhất 8 ký tự.'**
  String get errorPasswordShort;

  /// No description provided for @errorPasswordMismatch.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu nhập lại không khớp.'**
  String get errorPasswordMismatch;

  /// No description provided for @errorNameEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập tên hiển thị.'**
  String get errorNameEmpty;

  /// No description provided for @authErrorWrongPassword.
  ///
  /// In vi, this message translates to:
  /// **'Email hoặc mật khẩu không đúng.'**
  String get authErrorWrongPassword;

  /// No description provided for @authErrorUserNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy tài khoản với email này.'**
  String get authErrorUserNotFound;

  /// No description provided for @authErrorEmailInUse.
  ///
  /// In vi, this message translates to:
  /// **'Email này đã được dùng. Hãy đăng nhập.'**
  String get authErrorEmailInUse;

  /// No description provided for @authErrorWeakPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu quá yếu. Dùng ít nhất 8 ký tự.'**
  String get authErrorWeakPassword;

  /// No description provided for @authErrorNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Không có kết nối. Kiểm tra mạng rồi thử lại.'**
  String get authErrorNetwork;

  /// No description provided for @authErrorUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập không thành công. Thử lại sau.'**
  String get authErrorUnknown;

  /// No description provided for @errorGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Có lỗi xảy ra. Thử lại sau nhé.'**
  String get errorGeneric;

  /// No description provided for @roleTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bạn muốn làm gì?'**
  String get roleTitle;

  /// No description provided for @roleCustomerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thuê nhiếp ảnh gia'**
  String get roleCustomerTitle;

  /// No description provided for @roleCustomerBody.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá ảnh đẹp, đặt lịch chụp trong vài chạm.'**
  String get roleCustomerBody;

  /// No description provided for @rolePhotographerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhận chụp'**
  String get rolePhotographerTitle;

  /// No description provided for @rolePhotographerBody.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ảnh, nhận yêu cầu, quản lý lịch và doanh thu.'**
  String get rolePhotographerBody;

  /// No description provided for @roleContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get roleContinue;

  /// No description provided for @emptyExploreTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá theo dịch vụ và địa điểm'**
  String get emptyExploreTitle;

  /// No description provided for @emptyExploreBody.
  ///
  /// In vi, this message translates to:
  /// **'Chân dung, cưới, gia đình, kỷ yếu và hơn thế.'**
  String get emptyExploreBody;

  /// No description provided for @emptyBookingsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp tiếp theo bắt đầu từ đây'**
  String get emptyBookingsTitle;

  /// No description provided for @emptyBookingsBody.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu và lịch chụp của bạn sẽ hiện ở đây.'**
  String get emptyBookingsBody;

  /// No description provided for @emptyWorkTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có yêu cầu nào'**
  String get emptyWorkTitle;

  /// No description provided for @emptyWorkBody.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thiện hồ sơ và đăng ảnh để được tìm thấy.'**
  String get emptyWorkBody;

  /// No description provided for @profileRoleCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Khách hàng'**
  String get profileRoleCustomer;

  /// No description provided for @profileRolePhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia'**
  String get profileRolePhotographer;

  /// No description provided for @settingsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get settingsTitle;

  /// No description provided for @settingsAccount.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản'**
  String get settingsAccount;

  /// No description provided for @settingsEditProfile.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa hồ sơ'**
  String get settingsEditProfile;

  /// No description provided for @settingsEditProfileBody.
  ///
  /// In vi, this message translates to:
  /// **'Tên hiển thị'**
  String get settingsEditProfileBody;

  /// No description provided for @settingsPhone.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại'**
  String get settingsPhone;

  /// No description provided for @settingsPhoneEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thêm'**
  String get settingsPhoneEmpty;

  /// No description provided for @settingsPhoneAdded.
  ///
  /// In vi, this message translates to:
  /// **'Đã thêm'**
  String get settingsPhoneAdded;

  /// No description provided for @settingsPhoneMasked.
  ///
  /// In vi, this message translates to:
  /// **'•••• {last4}'**
  String settingsPhoneMasked(String last4);

  /// No description provided for @settingsSkills.
  ///
  /// In vi, this message translates to:
  /// **'Kỹ năng'**
  String get settingsSkills;

  /// No description provided for @settingsSkillsBody.
  ///
  /// In vi, this message translates to:
  /// **'Thể loại, mức độ và phong cách'**
  String get settingsSkillsBody;

  /// No description provided for @settingsPublicProfile.
  ///
  /// In vi, this message translates to:
  /// **'Xem hồ sơ công khai'**
  String get settingsPublicProfile;

  /// No description provided for @settingsPublicProfileBody.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ như khách nhìn thấy'**
  String get settingsPublicProfileBody;

  /// No description provided for @settingsAppearance.
  ///
  /// In vi, this message translates to:
  /// **'Giao diện'**
  String get settingsAppearance;

  /// No description provided for @themeDark.
  ///
  /// In vi, this message translates to:
  /// **'Tối'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In vi, this message translates to:
  /// **'Sáng'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In vi, this message translates to:
  /// **'Theo hệ thống'**
  String get themeSystem;

  /// No description provided for @settingsButtonStyle.
  ///
  /// In vi, this message translates to:
  /// **'Kiểu nút chính'**
  String get settingsButtonStyle;

  /// No description provided for @buttonStyleGradient.
  ///
  /// In vi, this message translates to:
  /// **'Gradient theo giao diện'**
  String get buttonStyleGradient;

  /// No description provided for @buttonStyleAvatar.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh đại diện làm mờ'**
  String get buttonStyleAvatar;

  /// No description provided for @buttonStyleAvatarNeedsPhoto.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh đại diện trong hồ sơ để dùng kiểu này.'**
  String get buttonStyleAvatarNeedsPhoto;

  /// No description provided for @settingsButtonPreview.
  ///
  /// In vi, this message translates to:
  /// **'Xem trước nút'**
  String get settingsButtonPreview;

  /// No description provided for @settingsMode.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ'**
  String get settingsMode;

  /// No description provided for @settingsButtonGradientShort.
  ///
  /// In vi, this message translates to:
  /// **'Gradient'**
  String get settingsButtonGradientShort;

  /// No description provided for @settingsStudioAddress.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ studio'**
  String get settingsStudioAddress;

  /// No description provided for @settingsStudioAddressEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có địa chỉ'**
  String get settingsStudioAddressEmpty;

  /// No description provided for @settingsAreaConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Chọn lại khu vực hoạt động của bạn'**
  String get settingsAreaConfirm;

  /// No description provided for @settingsVerify.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh & nhận đơn'**
  String get settingsVerify;

  /// No description provided for @settingsVerifyBody.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh danh tính để bắt đầu nhận đơn'**
  String get settingsVerifyBody;

  /// No description provided for @settingsMyStudio.
  ///
  /// In vi, this message translates to:
  /// **'Studio của tôi'**
  String get settingsMyStudio;

  /// No description provided for @settingsMyStudioBody.
  ///
  /// In vi, this message translates to:
  /// **'Studio đang ở, việc được giao, lời mời'**
  String get settingsMyStudioBody;

  /// No description provided for @settingsStudioMembers.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên studio'**
  String get settingsStudioMembers;

  /// No description provided for @settingsStudioMembersBody.
  ///
  /// In vi, this message translates to:
  /// **'Mời thợ, giao việc cho thành viên'**
  String get settingsStudioMembersBody;

  /// No description provided for @settingsDeveloper.
  ///
  /// In vi, this message translates to:
  /// **'Dành cho nhà phát triển'**
  String get settingsDeveloper;

  /// No description provided for @settingsShowScreenCodes.
  ///
  /// In vi, this message translates to:
  /// **'Hiện mã màn hình'**
  String get settingsShowScreenCodes;

  /// No description provided for @settingsShowScreenCodesBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhãn Sxx ở góc trên trái mỗi màn, để gọi tên màn khi cần chỉnh sửa.'**
  String get settingsShowScreenCodesBody;

  /// No description provided for @editProfileTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa hồ sơ'**
  String get editProfileTitle;

  /// No description provided for @editProfileSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get editProfileSave;

  /// No description provided for @editProfileSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu hồ sơ.'**
  String get editProfileSaved;

  /// No description provided for @editProfileError.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được hồ sơ. Kiểm tra mạng rồi thử lại.'**
  String get editProfileError;

  /// No description provided for @editProfileChangeAvatar.
  ///
  /// In vi, this message translates to:
  /// **'Đổi ảnh đại diện'**
  String get editProfileChangeAvatar;

  /// No description provided for @editProfileAvatarSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã đổi ảnh đại diện.'**
  String get editProfileAvatarSaved;

  /// No description provided for @editProfileAvatarError.
  ///
  /// In vi, this message translates to:
  /// **'Không đổi được ảnh. Thử lại nhé.'**
  String get editProfileAvatarError;

  /// No description provided for @profileOfferPhotographerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tôi là nhiếp ảnh gia'**
  String get profileOfferPhotographerTitle;

  /// No description provided for @profileOfferPhotographerBody.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ảnh, nhận booking và quản lý lịch. Bạn vẫn đổi lại được bất cứ lúc nào.'**
  String get profileOfferPhotographerBody;

  /// No description provided for @profileOfferCustomerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tôi cần đặt lịch'**
  String get profileOfferCustomerTitle;

  /// No description provided for @profileOfferCustomerBody.
  ///
  /// In vi, this message translates to:
  /// **'Tìm nhiếp ảnh gia, đặt lịch và nhắn tin. Bạn vẫn đổi lại được bất cứ lúc nào.'**
  String get profileOfferCustomerBody;

  /// No description provided for @profileSwitchToCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển qua chế độ đặt lịch'**
  String get profileSwitchToCustomer;

  /// No description provided for @profileSwitchToPhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển qua chế độ nhiếp ảnh'**
  String get profileSwitchToPhotographer;

  /// No description provided for @profileSwitchedToCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Đã chuyển qua chế độ đặt lịch.'**
  String get profileSwitchedToCustomer;

  /// No description provided for @profileSwitchedToPhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Đã chuyển qua chế độ nhiếp ảnh.'**
  String get profileSwitchedToPhotographer;

  /// No description provided for @profileSetupTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thiện hồ sơ nhiếp ảnh gia'**
  String get profileSetupTitle;

  /// No description provided for @profileSetupBody.
  ///
  /// In vi, this message translates to:
  /// **'Còn vài bước nữa để khách tìm thấy và đặt lịch với bạn.'**
  String get profileSetupBody;

  /// No description provided for @profileSetupContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục thiết lập'**
  String get profileSetupContinue;

  /// No description provided for @profileSwitchError.
  ///
  /// In vi, this message translates to:
  /// **'Không đổi được chế độ. Kiểm tra mạng rồi thử lại.'**
  String get profileSwitchError;

  /// S09.01 counts row: label under the number of the user's own posts.
  ///
  /// In vi, this message translates to:
  /// **'bài đăng'**
  String get profilePostsCount;

  /// S09.01 counts row: shown only once S19 exists (savedListsReadyProvider).
  ///
  /// In vi, this message translates to:
  /// **'đang theo dõi'**
  String get profileFollowingCount;

  /// S09.01 counts row: shown only once S19 exists (savedListsReadyProvider).
  ///
  /// In vi, this message translates to:
  /// **'đã lưu'**
  String get profileSavedCount;

  /// S09.01 kind chip: all of the user's posts.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả · {n}'**
  String profileFilterAll(int n);

  /// S09.01 kind chip: work posts.
  ///
  /// In vi, this message translates to:
  /// **'Tác phẩm · {n}'**
  String profileFilterWork(int n);

  /// S09.01 kind chip: photos shared after a real shoot.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp · {n}'**
  String profileFilterRealShoot(int n);

  /// S09.01 kind chip: event shares.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện · {n}'**
  String profileFilterEventShare(int n);

  /// S09.01 corner tag on a real-shoot tile under "Tất cả".
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp'**
  String get profileTagRealShoot;

  /// S09.01 corner tag on an event-share tile under "Tất cả".
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện'**
  String get profileTagEventShare;

  /// No description provided for @profileEmptyPhotographerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có bài đăng'**
  String get profileEmptyPhotographerTitle;

  /// No description provided for @profileEmptyPhotographerAction.
  ///
  /// In vi, this message translates to:
  /// **'Đăng bài đầu tiên'**
  String get profileEmptyPhotographerAction;

  /// No description provided for @profileEmptyCustomerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ảnh nào'**
  String get profileEmptyCustomerTitle;

  /// No description provided for @profileEmptyCustomerBody.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh bạn chia sẻ sau buổi chụp sẽ hiện ở đây'**
  String get profileEmptyCustomerBody;

  /// No description provided for @profilePostsError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được bài đăng.'**
  String get profilePostsError;

  /// S09.01 row under the grid when the next page failed; tapping it asks again.
  ///
  /// In vi, this message translates to:
  /// **'Không tải thêm được. Thử lại'**
  String get profilePostsMoreError;

  /// S09.01 spoken label of a grid tile whose post has no caption.
  ///
  /// In vi, this message translates to:
  /// **'Bài đăng {n}'**
  String profilePostTile(int n);

  /// No description provided for @statusRequested.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi'**
  String get statusRequested;

  /// No description provided for @statusAccepted.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận'**
  String get statusAccepted;

  /// No description provided for @statusDeclined.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get statusDeclined;

  /// No description provided for @statusExpired.
  ///
  /// In vi, this message translates to:
  /// **'Hết hạn'**
  String get statusExpired;

  /// No description provided for @statusCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ'**
  String get statusCancelled;

  /// No description provided for @statusUpcoming.
  ///
  /// In vi, this message translates to:
  /// **'Sắp tới'**
  String get statusUpcoming;

  /// No description provided for @statusShot.
  ///
  /// In vi, this message translates to:
  /// **'Chờ bàn giao'**
  String get statusShot;

  /// No description provided for @statusDelivered.
  ///
  /// In vi, this message translates to:
  /// **'Chờ duyệt ảnh'**
  String get statusDelivered;

  /// No description provided for @statusRevisionRequested.
  ///
  /// In vi, this message translates to:
  /// **'Cần chỉnh sửa'**
  String get statusRevisionRequested;

  /// No description provided for @statusApproved.
  ///
  /// In vi, this message translates to:
  /// **'Đã đồng ý ảnh'**
  String get statusApproved;

  /// No description provided for @statusCompleted.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thành'**
  String get statusCompleted;

  /// No description provided for @statusReviewed.
  ///
  /// In vi, this message translates to:
  /// **'Đã đánh giá'**
  String get statusReviewed;

  /// No description provided for @sessionErrorTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được tài khoản'**
  String get sessionErrorTitle;

  /// No description provided for @sessionErrorBody.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra kết nối mạng rồi thử lại. Nếu vẫn lỗi, hãy đăng xuất và đăng nhập lại.'**
  String get sessionErrorBody;

  /// No description provided for @retry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get retry;

  /// No description provided for @roleSaveError.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được lựa chọn. Kiểm tra mạng rồi thử lại.'**
  String get roleSaveError;

  /// No description provided for @verifiedLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác minh'**
  String get verifiedLabel;

  /// No description provided for @freeTag.
  ///
  /// In vi, this message translates to:
  /// **'Không thu phí'**
  String get freeTag;

  /// S04.03 (be#67) badge near the money summary: orders left without platform fee.
  ///
  /// In vi, this message translates to:
  /// **'Còn {count} đơn miễn phí'**
  String freeOrdersLeft(int count);

  /// No description provided for @freeBannerBody.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký để giữ chỗ, không cần thanh toán'**
  String get freeBannerBody;

  /// No description provided for @capacityUsed.
  ///
  /// In vi, this message translates to:
  /// **'{used} / {total} đã đăng ký'**
  String capacityUsed(int used, int total);

  /// No description provided for @stepProgressCount.
  ///
  /// In vi, this message translates to:
  /// **'{current} / {total}'**
  String stepProgressCount(int current, int total);

  /// No description provided for @stepProgressSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Bước {current} trên {total}'**
  String stepProgressSemantics(int current, int total);

  /// No description provided for @phoneLabel.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại'**
  String get phoneLabel;

  /// No description provided for @phoneCodeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mã'**
  String get phoneCodeLabel;

  /// No description provided for @phoneCodeSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Mã +84'**
  String get phoneCodeSemantics;

  /// No description provided for @phoneRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số điện thoại'**
  String get phoneRequired;

  /// No description provided for @phoneInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại chưa đúng. Ví dụ: 903 123 456'**
  String get phoneInvalid;

  /// No description provided for @phoneInvalidInternational.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số có mã quốc gia, ví dụ: +1 415 555 2671'**
  String get phoneInvalidInternational;

  /// No description provided for @addPhoneTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thêm số điện thoại để đặt lịch'**
  String get addPhoneTitle;

  /// No description provided for @addPhoneBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia sẽ gọi hoặc nhắn Zalo/WhatsApp cho bạn để chốt chi tiết.'**
  String get addPhoneBody;

  /// No description provided for @addPhoneExample.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: 0903 123 456. Chưa cần mã xác minh; bước xác minh sẽ bổ sung sau.'**
  String get addPhoneExample;

  /// No description provided for @allowZaloLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép liên hệ qua Zalo'**
  String get allowZaloLabel;

  /// No description provided for @allowWhatsAppLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép liên hệ qua WhatsApp'**
  String get allowWhatsAppLabel;

  /// No description provided for @phonePrivacy.
  ///
  /// In vi, this message translates to:
  /// **'Số của bạn chỉ hiện với nhiếp ảnh gia sau khi bạn thanh toán.'**
  String get phonePrivacy;

  /// No description provided for @editProfilePhoneHint.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại chỉ hiện với nhiếp ảnh gia sau khi bạn thanh toán.'**
  String get editProfilePhoneHint;

  /// No description provided for @addPhoneSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu và tiếp tục'**
  String get addPhoneSave;

  /// No description provided for @phoneSaveError.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được số điện thoại. Thử lại nhé.'**
  String get phoneSaveError;

  /// No description provided for @contactLabel.
  ///
  /// In vi, this message translates to:
  /// **'Liên hệ'**
  String get contactLabel;

  /// No description provided for @contactCall.
  ///
  /// In vi, this message translates to:
  /// **'Gọi điện'**
  String get contactCall;

  /// No description provided for @contactCallShort.
  ///
  /// In vi, this message translates to:
  /// **'Gọi'**
  String get contactCallShort;

  /// No description provided for @contactZalo.
  ///
  /// In vi, this message translates to:
  /// **'Zalo'**
  String get contactZalo;

  /// No description provided for @contactWhatsApp.
  ///
  /// In vi, this message translates to:
  /// **'WhatsApp'**
  String get contactWhatsApp;

  /// No description provided for @contactInquiry.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn tin hỏi trước'**
  String get contactInquiry;

  /// No description provided for @contactOpening.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở liên hệ'**
  String get contactOpening;

  /// No description provided for @contactLockedHint.
  ///
  /// In vi, this message translates to:
  /// **'Liên hệ qua điện thoại mở sau khi bạn đặt lịch'**
  String get contactLockedHint;

  /// No description provided for @contactOpenError.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được liên hệ. Thử lại nhé.'**
  String get contactOpenError;

  /// No description provided for @setupFlowTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ nhiếp ảnh gia'**
  String get setupFlowTitle;

  /// No description provided for @setupContactTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực và liên hệ'**
  String get setupContactTitle;

  /// No description provided for @setupContactArea.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực phục vụ'**
  String get setupContactArea;

  /// No description provided for @setupContactCity.
  ///
  /// In vi, this message translates to:
  /// **'Thành phố'**
  String get setupContactCity;

  /// No description provided for @setupContactRadius.
  ///
  /// In vi, this message translates to:
  /// **'Bán kính phục vụ'**
  String get setupContactRadius;

  /// No description provided for @setupRadiusValue.
  ///
  /// In vi, this message translates to:
  /// **'{km} km'**
  String setupRadiusValue(int km);

  /// No description provided for @setupContactPhone.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại · bắt buộc'**
  String get setupContactPhone;

  /// No description provided for @setupContactChannels.
  ///
  /// In vi, this message translates to:
  /// **'Chọn kênh khách được dùng để liên hệ bạn.'**
  String get setupContactChannels;

  /// No description provided for @setupChannelCall.
  ///
  /// In vi, this message translates to:
  /// **'Gọi điện'**
  String get setupChannelCall;

  /// No description provided for @setupChannelCallHint.
  ///
  /// In vi, this message translates to:
  /// **'Dùng số trên'**
  String get setupChannelCallHint;

  /// No description provided for @setupChannelZalo.
  ///
  /// In vi, this message translates to:
  /// **'Zalo'**
  String get setupChannelZalo;

  /// No description provided for @setupChannelZaloHint.
  ///
  /// In vi, this message translates to:
  /// **'Dùng số trên'**
  String get setupChannelZaloHint;

  /// No description provided for @setupZaloOwn.
  ///
  /// In vi, this message translates to:
  /// **'Số Zalo riêng (để trống nếu dùng số trên)'**
  String get setupZaloOwn;

  /// No description provided for @setupChannelWhatsApp.
  ///
  /// In vi, this message translates to:
  /// **'WhatsApp'**
  String get setupChannelWhatsApp;

  /// No description provided for @setupChannelWhatsAppHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số riêng nếu khác'**
  String get setupChannelWhatsAppHint;

  /// No description provided for @setupWhatsAppOwn.
  ///
  /// In vi, this message translates to:
  /// **'Số WhatsApp có mã quốc gia (để trống nếu dùng số trên)'**
  String get setupWhatsAppOwn;

  /// No description provided for @setupInAppOnly.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ nhận tin nhắn trong app'**
  String get setupInAppOnly;

  /// No description provided for @setupInAppOnlyHint.
  ///
  /// In vi, this message translates to:
  /// **'Khách chỉ nhắn được trong ứng dụng. Bạn có thể bật gọi, Zalo hay WhatsApp sau.'**
  String get setupInAppOnlyHint;

  /// No description provided for @setupContactPrivacy.
  ///
  /// In vi, this message translates to:
  /// **'Số của bạn không hiện công khai. Khách chỉ dùng được các kênh này sau khi đã đặt lịch.'**
  String get setupContactPrivacy;

  /// No description provided for @setupContactBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get setupContactBack;

  /// No description provided for @setupContactFinish.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất'**
  String get setupContactFinish;

  /// No description provided for @setupCityRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập thành phố bạn nhận việc'**
  String get setupCityRequired;

  /// No description provided for @setupNoChannel.
  ///
  /// In vi, this message translates to:
  /// **'Bật ít nhất một kênh, hoặc chọn \"Chỉ nhận tin nhắn trong app\".'**
  String get setupNoChannel;

  /// No description provided for @setupWhatsAppNeedsNumber.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số WhatsApp có mã quốc gia, ví dụ +1 415 555 2671'**
  String get setupWhatsAppNeedsNumber;

  /// No description provided for @setupSaveError.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được thiết lập. Kiểm tra mạng rồi thử lại.'**
  String get setupSaveError;

  /// No description provided for @setupBioLabel.
  ///
  /// In vi, this message translates to:
  /// **'Giới thiệu'**
  String get setupBioLabel;

  /// No description provided for @setupBioHint.
  ///
  /// In vi, this message translates to:
  /// **'Ánh sáng tự nhiên, ít dàn dựng. Chuyên chân dung ngoài trời ở Sài Gòn.'**
  String get setupBioHint;

  /// No description provided for @setupEquipmentLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị (không bắt buộc)'**
  String get setupEquipmentLabel;

  /// No description provided for @setupEquipmentHint.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: Sony A7 IV'**
  String get setupEquipmentHint;

  /// No description provided for @setupEquipmentAdd.
  ///
  /// In vi, this message translates to:
  /// **'Thêm thiết bị'**
  String get setupEquipmentAdd;

  /// No description provided for @setupEquipmentRemove.
  ///
  /// In vi, this message translates to:
  /// **'Xoá {item}'**
  String setupEquipmentRemove(String item);

  /// No description provided for @setupEquipmentFull.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 8 thiết bị.'**
  String get setupEquipmentFull;

  /// No description provided for @setupNext.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get setupNext;

  /// No description provided for @introBioRequired.
  ///
  /// In vi, this message translates to:
  /// **'Viết vài dòng giới thiệu'**
  String get introBioRequired;

  /// No description provided for @introBioTooLong.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 300 ký tự'**
  String get introBioTooLong;

  /// No description provided for @setupServicesHeading.
  ///
  /// In vi, this message translates to:
  /// **'Gói dịch vụ'**
  String get setupServicesHeading;

  /// No description provided for @setupServiceHint.
  ///
  /// In vi, this message translates to:
  /// **'Khách đặt theo gói. Cần ít nhất một gói để hồ sơ hiện trong Tìm thợ ảnh.'**
  String get setupServiceHint;

  /// No description provided for @setupNoPackages.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có gói nào. Thêm gói đầu tiên bên dưới.'**
  String get setupNoPackages;

  /// No description provided for @setupNeedPackage.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ít nhất một gói để tiếp tục.'**
  String get setupNeedPackage;

  /// No description provided for @setupPackagesLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được danh sách gói.'**
  String get setupPackagesLoadError;

  /// No description provided for @packageNameLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên gói'**
  String get packageNameLabel;

  /// No description provided for @packageNameHint.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: Chân dung 2 giờ'**
  String get packageNameHint;

  /// No description provided for @packageDurationLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thời lượng'**
  String get packageDurationLabel;

  /// No description provided for @durationHours.
  ///
  /// In vi, this message translates to:
  /// **'{hours} giờ'**
  String durationHours(String hours);

  /// No description provided for @packageDeliveryLabel.
  ///
  /// In vi, this message translates to:
  /// **'Giao sau'**
  String get packageDeliveryLabel;

  /// No description provided for @packageDeliverySuffix.
  ///
  /// In vi, this message translates to:
  /// **'ngày'**
  String get packageDeliverySuffix;

  /// No description provided for @packagePhotos.
  ///
  /// In vi, this message translates to:
  /// **'{count} ảnh'**
  String packagePhotos(int count);

  /// No description provided for @packageDelivery.
  ///
  /// In vi, this message translates to:
  /// **'{days, plural, =0{giao trong ngày} other{giao {days} ngày}}'**
  String packageDelivery(int days);

  /// No description provided for @packageHideTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn gói này?'**
  String get packageHideTitle;

  /// No description provided for @packageHideBody.
  ///
  /// In vi, this message translates to:
  /// **'Khách sẽ không thấy và không đặt được gói này nữa. Bài đăng cũ vẫn giữ nguyên.'**
  String get packageHideBody;

  /// No description provided for @packageHideConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn gói'**
  String get packageHideConfirm;

  /// No description provided for @packageKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get packageKeep;

  /// No description provided for @packageAdded.
  ///
  /// In vi, this message translates to:
  /// **'Đã thêm gói.'**
  String get packageAdded;

  /// No description provided for @packageSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu gói.'**
  String get packageSaved;

  /// No description provided for @packageHidden.
  ///
  /// In vi, this message translates to:
  /// **'Đã ẩn gói.'**
  String get packageHidden;

  /// No description provided for @packageDurationRequired.
  ///
  /// In vi, this message translates to:
  /// **'Chọn thời lượng'**
  String get packageDurationRequired;

  /// No description provided for @packageCountInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số từ 0 đến 2000'**
  String get packageCountInvalid;

  /// No description provided for @packageDaysInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số ngày từ 0 đến 90'**
  String get packageDaysInvalid;

  /// No description provided for @locationPromptTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện gần bạn'**
  String get locationPromptTitle;

  /// No description provided for @locationPromptBody.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép dùng vị trí để gợi ý sự kiện trong bán kính 25 km. Vị trí chỉ xử lý trên máy.'**
  String get locationPromptBody;

  /// No description provided for @locationAllow.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép'**
  String get locationAllow;

  /// No description provided for @locationLater.
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get locationLater;

  /// No description provided for @locationChooseArea.
  ///
  /// In vi, this message translates to:
  /// **'Chọn khu vực'**
  String get locationChooseArea;

  /// No description provided for @eventTypePhotoWalk.
  ///
  /// In vi, this message translates to:
  /// **'Photo walk'**
  String get eventTypePhotoWalk;

  /// No description provided for @eventTypeMiniSession.
  ///
  /// In vi, this message translates to:
  /// **'Mini session'**
  String get eventTypeMiniSession;

  /// No description provided for @eventTypeWorkshop.
  ///
  /// In vi, this message translates to:
  /// **'Workshop'**
  String get eventTypeWorkshop;

  /// No description provided for @eventTypeCosplay.
  ///
  /// In vi, this message translates to:
  /// **'Cosplay'**
  String get eventTypeCosplay;

  /// No description provided for @eventTypeOther.
  ///
  /// In vi, this message translates to:
  /// **'Khác'**
  String get eventTypeOther;

  /// No description provided for @eventSeatsLeft.
  ///
  /// In vi, this message translates to:
  /// **'Còn {n} chỗ'**
  String eventSeatsLeft(int n);

  /// No description provided for @eventSoldOut.
  ///
  /// In vi, this message translates to:
  /// **'Hết chỗ'**
  String get eventSoldOut;

  /// No description provided for @eventMonthShort.
  ///
  /// In vi, this message translates to:
  /// **'T{month}'**
  String eventMonthShort(int month);

  /// No description provided for @areaPickerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn khu vực của bạn'**
  String get areaPickerTitle;

  /// No description provided for @areaPickerBody.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí đang tắt. Chọn khu vực để xem sự kiện quanh đó, hoặc bật vị trí trong Cài đặt.'**
  String get areaPickerBody;

  /// No description provided for @areaPickerBodyOn.
  ///
  /// In vi, this message translates to:
  /// **'Chọn khu vực để xem sự kiện quanh đó.'**
  String get areaPickerBodyOn;

  /// No description provided for @areaPickerOpenSettings.
  ///
  /// In vi, this message translates to:
  /// **'Mở Cài đặt để bật vị trí'**
  String get areaPickerOpenSettings;

  /// No description provided for @areaPickerUse.
  ///
  /// In vi, this message translates to:
  /// **'Dùng khu vực này'**
  String get areaPickerUse;

  /// No description provided for @areaPickerUseDevice.
  ///
  /// In vi, this message translates to:
  /// **'Dùng vị trí của tôi'**
  String get areaPickerUseDevice;

  /// No description provided for @areaPickerSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm quận, thành phố'**
  String get areaPickerSearch;

  /// No description provided for @areaPickerNoMatch.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy khu vực'**
  String get areaPickerNoMatch;

  /// No description provided for @suggestPickFromList.
  ///
  /// In vi, this message translates to:
  /// **'Chọn một địa điểm trong danh sách'**
  String get suggestPickFromList;

  /// No description provided for @suggestFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được gợi ý. Thử lại sau.'**
  String get suggestFailed;

  /// No description provided for @suggestNoMatch.
  ///
  /// In vi, this message translates to:
  /// **'Không có gợi ý phù hợp'**
  String get suggestNoMatch;

  /// No description provided for @placeRecentTag.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn gần đây'**
  String get placeRecentTag;

  /// No description provided for @areaDeviceFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không lấy được vị trí. Chọn một khu vực hoặc thử lại.'**
  String get areaDeviceFailed;

  /// No description provided for @exploreAround.
  ///
  /// In vi, this message translates to:
  /// **'Quanh {area} · vị trí gần đúng'**
  String exploreAround(String area);

  /// No description provided for @exploreAroundMe.
  ///
  /// In vi, this message translates to:
  /// **'Quanh bạn · vị trí gần đúng'**
  String get exploreAroundMe;

  /// No description provided for @exploreChange.
  ///
  /// In vi, this message translates to:
  /// **'Đổi'**
  String get exploreChange;

  /// No description provided for @exploreRadius.
  ///
  /// In vi, this message translates to:
  /// **'{km} km'**
  String exploreRadius(int km);

  /// No description provided for @exploreThisWeek.
  ///
  /// In vi, this message translates to:
  /// **'Tuần này'**
  String get exploreThisWeek;

  /// No description provided for @exploreWeekend.
  ///
  /// In vi, this message translates to:
  /// **'Cuối tuần'**
  String get exploreWeekend;

  /// No description provided for @exploreNearbyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện gần bạn'**
  String get exploreNearbyTitle;

  /// No description provided for @exploreEventsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện chụp ảnh'**
  String get exploreEventsTitle;

  /// No description provided for @exploreSeeAll.
  ///
  /// In vi, this message translates to:
  /// **'Xem tất cả'**
  String get exploreSeeAll;

  /// No description provided for @exploreNoneNearby.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có sự kiện gần bạn'**
  String get exploreNoneNearby;

  /// No description provided for @exploreWiden.
  ///
  /// In vi, this message translates to:
  /// **'Tăng bán kính'**
  String get exploreWiden;

  /// No description provided for @exploreTabServices.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ'**
  String get exploreTabServices;

  /// No description provided for @exploreTabPlaces.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm'**
  String get exploreTabPlaces;

  /// No description provided for @exploreTabStyles.
  ///
  /// In vi, this message translates to:
  /// **'Phong cách'**
  String get exploreTabStyles;

  /// No description provided for @exploreTabPhotographers.
  ///
  /// In vi, this message translates to:
  /// **'Thợ ảnh'**
  String get exploreTabPhotographers;

  /// No description provided for @explorePhotographersAll.
  ///
  /// In vi, this message translates to:
  /// **'Xem tất cả nhiếp ảnh gia'**
  String get explorePhotographersAll;

  /// No description provided for @exploreSearchHint.
  ///
  /// In vi, this message translates to:
  /// **'Tìm dịch vụ, địa điểm, tên thợ ảnh'**
  String get exploreSearchHint;

  /// No description provided for @exploreSearchIdle.
  ///
  /// In vi, this message translates to:
  /// **'Gõ tên dịch vụ, khu vực hoặc tên thợ ảnh.'**
  String get exploreSearchIdle;

  /// No description provided for @exploreSearchEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy “{query}”'**
  String exploreSearchEmptyTitle(String query);

  /// No description provided for @exploreSearchEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Thử từ ngắn hơn, hoặc gõ không dấu.'**
  String get exploreSearchEmptyBody;

  /// No description provided for @exploreSearchSeeAll.
  ///
  /// In vi, this message translates to:
  /// **'Xem tất cả thợ ảnh'**
  String get exploreSearchSeeAll;

  /// No description provided for @exploreSearchClear.
  ///
  /// In vi, this message translates to:
  /// **'Xoá'**
  String get exploreSearchClear;

  /// No description provided for @exploreCategoryPackages.
  ///
  /// In vi, this message translates to:
  /// **'{count} gói'**
  String exploreCategoryPackages(int count);

  /// No description provided for @exploreLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được sự kiện. Kiểm tra mạng rồi thử lại.'**
  String get exploreLoadError;

  /// No description provided for @eventDateSpoken.
  ///
  /// In vi, this message translates to:
  /// **'{weekday, select, 1{Thứ hai} 2{Thứ ba} 3{Thứ tư} 4{Thứ năm} 5{Thứ sáu} 6{Thứ bảy} other{Chủ nhật}}, ngày {day} tháng {month}'**
  String eventDateSpoken(String weekday, int day, int month);

  /// No description provided for @reasonsSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Gợi ý vì: {reasons}'**
  String reasonsSemantics(String reasons);

  /// #430 PhotographerCard meta (S02.06): median minutes to answer a booking request.
  ///
  /// In vi, this message translates to:
  /// **'Phản hồi ~{minutes} phút'**
  String photographerResponds(int minutes);

  /// No description provided for @photographerSessions.
  ///
  /// In vi, this message translates to:
  /// **'{n} buổi'**
  String photographerSessions(int n);

  /// No description provided for @priceFrom.
  ///
  /// In vi, this message translates to:
  /// **'từ'**
  String get priceFrom;

  /// No description provided for @priceFromValue.
  ///
  /// In vi, this message translates to:
  /// **'từ {price}'**
  String priceFromValue(String price);

  /// No description provided for @photographerCardProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ'**
  String get photographerCardProfile;

  /// No description provided for @photographerCardBook.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch'**
  String get photographerCardBook;

  /// No description provided for @skillChipFull.
  ///
  /// In vi, this message translates to:
  /// **'Đã đủ số lượng'**
  String get skillChipFull;

  /// No description provided for @completenessTitle.
  ///
  /// In vi, this message translates to:
  /// **'Độ khớp hồ sơ'**
  String get completenessTitle;

  /// No description provided for @completenessNone.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có điểm'**
  String get completenessNone;

  /// No description provided for @completenessPercent.
  ///
  /// In vi, this message translates to:
  /// **'{percent}%'**
  String completenessPercent(int percent);

  /// No description provided for @skillsLevelBasic.
  ///
  /// In vi, this message translates to:
  /// **'Cơ bản'**
  String get skillsLevelBasic;

  /// No description provided for @skillsLevelGood.
  ///
  /// In vi, this message translates to:
  /// **'Thành thạo'**
  String get skillsLevelGood;

  /// No description provided for @skillsLevelExpert.
  ///
  /// In vi, this message translates to:
  /// **'Chuyên sâu'**
  String get skillsLevelExpert;

  /// No description provided for @skillsLevelSemantics.
  ///
  /// In vi, this message translates to:
  /// **'{name}, mức {level}'**
  String skillsLevelSemantics(String name, String level);

  /// No description provided for @skillsExpertFull.
  ///
  /// In vi, this message translates to:
  /// **'Đã đủ 3 mức Chuyên sâu'**
  String get skillsExpertFull;

  /// No description provided for @skillEvidencePhoto.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh {index}'**
  String skillEvidencePhoto(int index);

  /// No description provided for @skillsCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} / {max}'**
  String skillsCount(int n, int max);

  /// No description provided for @skillEvidenceTitle.
  ///
  /// In vi, this message translates to:
  /// **'Minh chứng · {name}'**
  String skillEvidenceTitle(String name);

  /// No description provided for @skillEvidenceBody.
  ///
  /// In vi, this message translates to:
  /// **'Chọn 1–3 ảnh trong portfolio thể hiện rõ thể loại này. Ảnh minh chứng giúp xếp hạng đáng tin hơn.'**
  String get skillEvidenceBody;

  /// No description provided for @skillEvidenceDone.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get skillEvidenceDone;

  /// No description provided for @skillEvidenceEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Đăng bài trước'**
  String get skillEvidenceEmpty;

  /// No description provided for @skillEvidenceEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa có bài đăng nào. Đăng ảnh vào portfolio rồi quay lại chọn ảnh minh chứng.'**
  String get skillEvidenceEmptyBody;

  /// No description provided for @skillEvidenceEmptyAction.
  ///
  /// In vi, this message translates to:
  /// **'Đăng bài'**
  String get skillEvidenceEmptyAction;

  /// No description provided for @skillEvidenceMax.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 3 ảnh. Bỏ chọn một ảnh để chọn ảnh khác.'**
  String get skillEvidenceMax;

  /// No description provided for @skillEvidenceNeedOne.
  ///
  /// In vi, this message translates to:
  /// **'Mức Chuyên sâu cần ít nhất 1 ảnh'**
  String get skillEvidenceNeedOne;

  /// No description provided for @skillEvidenceLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được bài đăng của bạn.'**
  String get skillEvidenceLoadError;

  /// No description provided for @skillEvidenceLoadMore.
  ///
  /// In vi, this message translates to:
  /// **'Tải thêm'**
  String get skillEvidenceLoadMore;

  /// No description provided for @skillEvidenceLoadMoreRetry.
  ///
  /// In vi, this message translates to:
  /// **'Không tải thêm được. Thử lại'**
  String get skillEvidenceLoadMoreRetry;

  /// No description provided for @skillsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Kỹ năng'**
  String get skillsTitle;

  /// No description provided for @skillsIntro.
  ///
  /// In vi, this message translates to:
  /// **'Chọn đúng thể loại và mức độ để được gợi ý cho khách cần đúng việc đó.'**
  String get skillsIntro;

  /// No description provided for @skillsTypes.
  ///
  /// In vi, this message translates to:
  /// **'Thể loại chụp'**
  String get skillsTypes;

  /// No description provided for @skillsLevels.
  ///
  /// In vi, this message translates to:
  /// **'Mức độ'**
  String get skillsLevels;

  /// No description provided for @skillsMaxExpert.
  ///
  /// In vi, this message translates to:
  /// **'Chuyên sâu tối đa 3'**
  String get skillsMaxExpert;

  /// No description provided for @skillsEvidenceRow.
  ///
  /// In vi, this message translates to:
  /// **'{name}: {n} / 3 ảnh minh chứng'**
  String skillsEvidenceRow(String name, int n);

  /// No description provided for @skillsEvidenceEdit.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh'**
  String get skillsEvidenceEdit;

  /// No description provided for @skillsEvidenceNeeded.
  ///
  /// In vi, this message translates to:
  /// **'Mức Chuyên sâu cần ít nhất 1 ảnh minh chứng'**
  String get skillsEvidenceNeeded;

  /// No description provided for @skillsTooMany.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 6 thể loại'**
  String get skillsTooMany;

  /// No description provided for @skillsTooManyExpert.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ chọn tối đa 3 thể loại mức Chuyên sâu'**
  String get skillsTooManyExpert;

  /// No description provided for @skillsTooManyStyles.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 4 phong cách'**
  String get skillsTooManyStyles;

  /// No description provided for @skillsTooManyExtras.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 8 kỹ năng thêm'**
  String get skillsTooManyExtras;

  /// No description provided for @skillsTooManyAudiences.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 4 nhóm khách phù hợp'**
  String get skillsTooManyAudiences;

  /// No description provided for @skillsStyles.
  ///
  /// In vi, this message translates to:
  /// **'Phong cách'**
  String get skillsStyles;

  /// No description provided for @skillsExtras.
  ///
  /// In vi, this message translates to:
  /// **'Kỹ năng thêm'**
  String get skillsExtras;

  /// No description provided for @skillsLanguages.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ'**
  String get skillsLanguages;

  /// No description provided for @skillsAudiences.
  ///
  /// In vi, this message translates to:
  /// **'Khách phù hợp'**
  String get skillsAudiences;

  /// No description provided for @skillsYears.
  ///
  /// In vi, this message translates to:
  /// **'Kinh nghiệm'**
  String get skillsYears;

  /// No description provided for @skillsYearsSuffix.
  ///
  /// In vi, this message translates to:
  /// **'năm'**
  String get skillsYearsSuffix;

  /// No description provided for @skillsYearsRange.
  ///
  /// In vi, this message translates to:
  /// **'Từ 0 đến 50 năm'**
  String get skillsYearsRange;

  /// No description provided for @skillsNeedLang.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ít nhất 1 ngôn ngữ'**
  String get skillsNeedLang;

  /// No description provided for @skillsBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get skillsBack;

  /// No description provided for @skillsContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get skillsContinue;

  /// No description provided for @skillsSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu thay đổi'**
  String get skillsSave;

  /// No description provided for @skillsSaveError.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được kỹ năng. Thử lại nhé.'**
  String get skillsSaveError;

  /// No description provided for @skillsLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được kỹ năng.'**
  String get skillsLoadError;

  /// No description provided for @skillsFixIssues.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra lại các mục được đánh dấu'**
  String get skillsFixIssues;

  /// No description provided for @skillsDraftRestored.
  ///
  /// In vi, this message translates to:
  /// **'Đã mở lại bản nháp chưa lưu'**
  String get skillsDraftRestored;

  /// No description provided for @skillsHintSpecialty.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ít nhất 1 thể loại'**
  String get skillsHintSpecialty;

  /// No description provided for @skillsHintEvidence.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh minh chứng cho {name}'**
  String skillsHintEvidence(String name);

  /// No description provided for @skillsHintEvidenceAny.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh minh chứng cho thể loại Chuyên sâu'**
  String get skillsHintEvidenceAny;

  /// No description provided for @skillsHintStyles.
  ///
  /// In vi, this message translates to:
  /// **'Chọn phong cách'**
  String get skillsHintStyles;

  /// No description provided for @skillsHintLanguages.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngôn ngữ'**
  String get skillsHintLanguages;

  /// No description provided for @skillsHintAudiences.
  ///
  /// In vi, this message translates to:
  /// **'Chọn khách phù hợp'**
  String get skillsHintAudiences;

  /// No description provided for @skillsHintExtras.
  ///
  /// In vi, this message translates to:
  /// **'Chọn kỹ năng thêm'**
  String get skillsHintExtras;

  /// No description provided for @skillsHintDone.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ kỹ năng đã đầy đủ'**
  String get skillsHintDone;

  /// No description provided for @skillsFitSaveToScore.
  ///
  /// In vi, this message translates to:
  /// **'Lưu để tính độ khớp'**
  String get skillsFitSaveToScore;

  /// No description provided for @skillsFitSaveToUpdate.
  ///
  /// In vi, this message translates to:
  /// **'Lưu để cập nhật độ khớp'**
  String get skillsFitSaveToUpdate;

  /// No description provided for @skillsHintTarget.
  ///
  /// In vi, this message translates to:
  /// **'{hint} để lên {percent}%'**
  String skillsHintTarget(String hint, int percent);

  /// No description provided for @skillsEvidenceRemoved.
  ///
  /// In vi, this message translates to:
  /// **'Một số minh chứng không hợp lệ đã được gỡ'**
  String get skillsEvidenceRemoved;

  /// No description provided for @skillsLeaveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lưu bản nháp?'**
  String get skillsLeaveTitle;

  /// No description provided for @skillsLeaveBody.
  ///
  /// In vi, this message translates to:
  /// **'Thay đổi chưa được lưu vào hồ sơ. Giữ bản nháp trên máy để làm tiếp lần sau nhé.'**
  String get skillsLeaveBody;

  /// No description provided for @skillsLeaveKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ bản nháp'**
  String get skillsLeaveKeep;

  /// No description provided for @skillsLeaveDiscard.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thay đổi'**
  String get skillsLeaveDiscard;

  /// No description provided for @skillsRemoveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thể loại {name}?'**
  String skillsRemoveTitle(String name);

  /// No description provided for @skillsRemoveBody.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh minh chứng đã gắn cho thể loại này cũng sẽ bị gỡ.'**
  String get skillsRemoveBody;

  /// No description provided for @skillsRemoveKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get skillsRemoveKeep;

  /// No description provided for @skillsRemoveConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thể loại'**
  String get skillsRemoveConfirm;

  /// No description provided for @calendarMonthShort.
  ///
  /// In vi, this message translates to:
  /// **'Tháng {month}'**
  String calendarMonthShort(String month);

  /// No description provided for @calendarPrevMonth.
  ///
  /// In vi, this message translates to:
  /// **'Tháng trước'**
  String get calendarPrevMonth;

  /// No description provided for @calendarNextMonth.
  ///
  /// In vi, this message translates to:
  /// **'Tháng sau'**
  String get calendarNextMonth;

  /// No description provided for @calendarWeekdayShort.
  ///
  /// In vi, this message translates to:
  /// **'{weekday, select, mon{T2} tue{T3} wed{T4} thu{T5} fri{T6} sat{T7} other{CN}}'**
  String calendarWeekdayShort(String weekday);

  /// No description provided for @calendarWeekdayLong.
  ///
  /// In vi, this message translates to:
  /// **'{weekday, select, mon{Thứ 2} tue{Thứ 3} wed{Thứ 4} thu{Thứ 5} fri{Thứ 6} sat{Thứ 7} other{Chủ nhật}}'**
  String calendarWeekdayLong(String weekday);

  /// No description provided for @calendarDayTitle.
  ///
  /// In vi, this message translates to:
  /// **'{weekday}, {day}/{month}'**
  String calendarDayTitle(String weekday, String day, String month);

  /// No description provided for @dayStateFree.
  ///
  /// In vi, this message translates to:
  /// **'Rảnh'**
  String get dayStateFree;

  /// No description provided for @dayStatePending.
  ///
  /// In vi, this message translates to:
  /// **'Chờ nhận'**
  String get dayStatePending;

  /// No description provided for @dayStateBooked.
  ///
  /// In vi, this message translates to:
  /// **'Đã đặt'**
  String get dayStateBooked;

  /// No description provided for @dayStateOff.
  ///
  /// In vi, this message translates to:
  /// **'Nghỉ'**
  String get dayStateOff;

  /// No description provided for @calendarDayFull.
  ///
  /// In vi, this message translates to:
  /// **'Hết chỗ'**
  String get calendarDayFull;

  /// No description provided for @calendarHasEvent.
  ///
  /// In vi, this message translates to:
  /// **'có sự kiện'**
  String get calendarHasEvent;

  /// No description provided for @calendarToday.
  ///
  /// In vi, this message translates to:
  /// **'hôm nay'**
  String get calendarToday;

  /// No description provided for @myCalendarTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lịch của tôi'**
  String get myCalendarTitle;

  /// No description provided for @calendarMarkOff.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu nghỉ'**
  String get calendarMarkOff;

  /// No description provided for @calendarClearOff.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ nghỉ'**
  String get calendarClearOff;

  /// No description provided for @calendarUndo.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tác'**
  String get calendarUndo;

  /// No description provided for @calendarHint.
  ///
  /// In vi, this message translates to:
  /// **'Chạm ngày trống để đánh dấu Nghỉ. Khách sẽ không đặt được ngày đó.'**
  String get calendarHint;

  /// No description provided for @calendarRangeHint.
  ///
  /// In vi, this message translates to:
  /// **'Chạm ngày cuối để đánh dấu nghỉ cả khoảng.'**
  String get calendarRangeHint;

  /// No description provided for @calendarHasPlan.
  ///
  /// In vi, this message translates to:
  /// **'Ngày này đã có lịch'**
  String get calendarHasPlan;

  /// No description provided for @calendarMarkedOff.
  ///
  /// In vi, this message translates to:
  /// **'Đã đánh dấu nghỉ'**
  String get calendarMarkedOff;

  /// No description provided for @calendarMarkedOffMany.
  ///
  /// In vi, this message translates to:
  /// **'Đã đánh dấu nghỉ {count} ngày'**
  String calendarMarkedOffMany(int count);

  /// No description provided for @calendarClearedOff.
  ///
  /// In vi, this message translates to:
  /// **'Đã bỏ nghỉ'**
  String get calendarClearedOff;

  /// No description provided for @calendarOpenBooking.
  ///
  /// In vi, this message translates to:
  /// **'Xem lịch hẹn'**
  String get calendarOpenBooking;

  /// No description provided for @calendarOpenEvent.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý sự kiện'**
  String get calendarOpenEvent;

  /// No description provided for @calendarSaveError.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được lịch. Thử lại nhé.'**
  String get calendarSaveError;

  /// No description provided for @calendarLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được lịch.'**
  String get calendarLoadError;

  /// No description provided for @calendarPickDay.
  ///
  /// In vi, this message translates to:
  /// **'Chọn một ngày để xem chi tiết.'**
  String get calendarPickDay;

  /// No description provided for @createAddPhotos.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh'**
  String get createAddPhotos;

  /// No description provided for @createPhotosCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} / {max} ảnh'**
  String createPhotosCount(int n, int max);

  /// No description provided for @createCaptionLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả'**
  String get createCaptionLabel;

  /// No description provided for @createCaptionHint.
  ///
  /// In vi, this message translates to:
  /// **'Chiều muộn ở bến Bạch Đằng…'**
  String get createCaptionHint;

  /// No description provided for @createServiceLabel.
  ///
  /// In vi, this message translates to:
  /// **'Gói dịch vụ · bắt buộc'**
  String get createServiceLabel;

  /// No description provided for @createServicePick.
  ///
  /// In vi, this message translates to:
  /// **'Chọn gói'**
  String get createServicePick;

  /// No description provided for @createServiceTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn gói dịch vụ'**
  String get createServiceTitle;

  /// No description provided for @createServiceRequired.
  ///
  /// In vi, this message translates to:
  /// **'Chọn gói dịch vụ cho bài đăng'**
  String get createServiceRequired;

  /// No description provided for @createPhotosRequired.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ít nhất một ảnh'**
  String get createPhotosRequired;

  /// No description provided for @createNoServices.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa có gói dịch vụ nào. Thêm gói để đăng bài.'**
  String get createNoServices;

  /// No description provided for @createAddService.
  ///
  /// In vi, this message translates to:
  /// **'Thêm gói'**
  String get createAddService;

  /// No description provided for @createServicesError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được gói dịch vụ.'**
  String get createServicesError;

  /// No description provided for @createLocationLabel.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm'**
  String get createLocationLabel;

  /// No description provided for @createStyleLabel.
  ///
  /// In vi, this message translates to:
  /// **'Phong cách'**
  String get createStyleLabel;

  /// No description provided for @createStyleNone.
  ///
  /// In vi, this message translates to:
  /// **'Không chọn'**
  String get createStyleNone;

  /// No description provided for @createStyleTitle.
  ///
  /// In vi, this message translates to:
  /// **'Phong cách'**
  String get createStyleTitle;

  /// No description provided for @createPublish.
  ///
  /// In vi, this message translates to:
  /// **'Đăng'**
  String get createPublish;

  /// No description provided for @createRemove.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ ảnh'**
  String get createRemove;

  /// No description provided for @createMoveUp.
  ///
  /// In vi, this message translates to:
  /// **'Đưa lên'**
  String get createMoveUp;

  /// No description provided for @createMoveDown.
  ///
  /// In vi, this message translates to:
  /// **'Đưa xuống'**
  String get createMoveDown;

  /// No description provided for @createRetryPhoto.
  ///
  /// In vi, this message translates to:
  /// **'Tải lại ảnh'**
  String get createRetryPhoto;

  /// No description provided for @createUploading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải {percent}%'**
  String createUploading(int percent);

  /// No description provided for @createUploadFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được ảnh. Thử lại nhé.'**
  String get createUploadFailed;

  /// No description provided for @createPublishFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không đăng được bài. Kiểm tra mạng rồi thử lại.'**
  String get createPublishFailed;

  /// No description provided for @createPublished.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng bài'**
  String get createPublished;

  /// No description provided for @reasonFreeOnDate.
  ///
  /// In vi, this message translates to:
  /// **'Rảnh {day}'**
  String reasonFreeOnDate(String day);

  /// No description provided for @reasonSkillMatch.
  ///
  /// In vi, this message translates to:
  /// **'Chuyên {specialty}'**
  String reasonSkillMatch(String specialty);

  /// No description provided for @reasonNear.
  ///
  /// In vi, this message translates to:
  /// **'Cách {distance}'**
  String reasonNear(String distance);

  /// No description provided for @reasonTopRated.
  ///
  /// In vi, this message translates to:
  /// **'{pct}% cà chua từ {count} đánh giá'**
  String reasonTopRated(int pct, int count);

  /// No description provided for @reasonFastReply.
  ///
  /// In vi, this message translates to:
  /// **'Phản hồi nhanh'**
  String get reasonFastReply;

  /// No description provided for @reasonNewTalent.
  ///
  /// In vi, this message translates to:
  /// **'Mới tham gia'**
  String get reasonNewTalent;

  /// No description provided for @homePillFree.
  ///
  /// In vi, this message translates to:
  /// **'Rảnh {day} này'**
  String homePillFree(String day);

  /// No description provided for @engagementError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thực hiện được. Thử lại nhé.'**
  String get engagementError;

  /// No description provided for @back.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get back;

  /// No description provided for @homeGreeting.
  ///
  /// In vi, this message translates to:
  /// **'Chào {name}'**
  String homeGreeting(String name);

  /// No description provided for @homeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay chụp gì?'**
  String get homeTitle;

  /// No description provided for @homeForYou.
  ///
  /// In vi, this message translates to:
  /// **'Dành cho bạn'**
  String get homeForYou;

  /// No description provided for @homeFreeThisWeek.
  ///
  /// In vi, this message translates to:
  /// **'Rảnh tuần này'**
  String get homeFreeThisWeek;

  /// No description provided for @homeRealShoots.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp thật'**
  String get homeRealShoots;

  /// No description provided for @homeFromCustomers.
  ///
  /// In vi, this message translates to:
  /// **'Từ khách hàng'**
  String get homeFromCustomers;

  /// No description provided for @homeRealShootBy.
  ///
  /// In vi, this message translates to:
  /// **'Chụp bởi {name}'**
  String homeRealShootBy(String name);

  /// No description provided for @homeEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ảnh nào quanh bạn'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá nhiếp ảnh gia để thấy ảnh đẹp ở đây.'**
  String get homeEmptyBody;

  /// No description provided for @homeEmptyAction.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá nhiếp ảnh gia'**
  String get homeEmptyAction;

  /// No description provided for @homeLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được ảnh. Kiểm tra mạng rồi thử lại.'**
  String get homeLoadError;

  /// No description provided for @photoSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu ảnh'**
  String get photoSave;

  /// No description provided for @photoUnsave.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ lưu'**
  String get photoUnsave;

  /// No description provided for @photoBook.
  ///
  /// In vi, this message translates to:
  /// **'Đặt gói này'**
  String get photoBook;

  /// No description provided for @photoViewProfile.
  ///
  /// In vi, this message translates to:
  /// **'Xem hồ sơ'**
  String get photoViewProfile;

  /// No description provided for @photoFollow.
  ///
  /// In vi, this message translates to:
  /// **'Theo dõi'**
  String get photoFollow;

  /// No description provided for @photoFollowing.
  ///
  /// In vi, this message translates to:
  /// **'Đang theo dõi'**
  String get photoFollowing;

  /// No description provided for @photoRealShootBy.
  ///
  /// In vi, this message translates to:
  /// **'Chụp bởi {name} · gói {service}'**
  String photoRealShootBy(String name, String service);

  /// No description provided for @photoRealShootByName.
  ///
  /// In vi, this message translates to:
  /// **'Chụp bởi {name}'**
  String photoRealShootByName(String name);

  /// No description provided for @photoRemovedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bài đăng không còn'**
  String get photoRemovedTitle;

  /// No description provided for @photoRemovedBody.
  ///
  /// In vi, this message translates to:
  /// **'Bài đăng này đã bị gỡ hoặc không tồn tại.'**
  String get photoRemovedBody;

  /// No description provided for @photoBackHome.
  ///
  /// In vi, this message translates to:
  /// **'Về trang chủ'**
  String get photoBackHome;

  /// No description provided for @photoMoreOf.
  ///
  /// In vi, this message translates to:
  /// **'Thêm của {name}'**
  String photoMoreOf(String name);

  /// No description provided for @photoMoreProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ'**
  String get photoMoreProfile;

  /// No description provided for @photoItemLabel.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh {i}'**
  String photoItemLabel(int i);

  /// No description provided for @photoOtherPackages.
  ///
  /// In vi, this message translates to:
  /// **'Xem các gói khác'**
  String get photoOtherPackages;

  /// No description provided for @photoServiceInactive.
  ///
  /// In vi, this message translates to:
  /// **'Gói này đã ngừng'**
  String get photoServiceInactive;

  /// No description provided for @photoLike.
  ///
  /// In vi, this message translates to:
  /// **'Thích'**
  String get photoLike;

  /// No description provided for @photoUnlike.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thích'**
  String get photoUnlike;

  /// No description provided for @photoPageOf.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh {n} trên {total}'**
  String photoPageOf(int n, int total);

  /// No description provided for @photoLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được bài đăng. Kiểm tra mạng rồi thử lại.'**
  String get photoLoadError;

  /// No description provided for @photoSharePost.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ bài viết'**
  String get photoSharePost;

  /// No description provided for @photoShareCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép liên kết bài viết'**
  String get photoShareCopied;

  /// No description provided for @photoMoreOptions.
  ///
  /// In vi, this message translates to:
  /// **'Thêm tuỳ chọn'**
  String get photoMoreOptions;

  /// No description provided for @servicePhotos.
  ///
  /// In vi, this message translates to:
  /// **'{n} ảnh'**
  String servicePhotos(int n);

  /// No description provided for @serviceDelivery.
  ///
  /// In vi, this message translates to:
  /// **'giao sau {days} ngày'**
  String serviceDelivery(int days);

  /// No description provided for @serviceDurationMinutes.
  ///
  /// In vi, this message translates to:
  /// **'{m} phút'**
  String serviceDurationMinutes(int m);

  /// No description provided for @serviceDurationHours.
  ///
  /// In vi, this message translates to:
  /// **'{h} giờ'**
  String serviceDurationHours(int h);

  /// No description provided for @serviceDurationHoursMinutes.
  ///
  /// In vi, this message translates to:
  /// **'{h} giờ {m} phút'**
  String serviceDurationHoursMinutes(int h, int m);

  /// No description provided for @findDate.
  ///
  /// In vi, this message translates to:
  /// **'Ngày'**
  String get findDate;

  /// No description provided for @findService.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ'**
  String get findService;

  /// No description provided for @findPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá'**
  String get findPrice;

  /// No description provided for @findRating.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá'**
  String get findRating;

  /// No description provided for @findNearMe.
  ///
  /// In vi, this message translates to:
  /// **'Quanh bạn'**
  String get findNearMe;

  /// No description provided for @findCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} nhiếp ảnh gia'**
  String findCount(String count);

  /// No description provided for @findCountOnDay.
  ///
  /// In vi, this message translates to:
  /// **'{count} nhiếp ảnh gia rảnh {day}'**
  String findCountOnDay(String count, String day);

  /// No description provided for @findSortBest.
  ///
  /// In vi, this message translates to:
  /// **'Phù hợp nhất'**
  String get findSortBest;

  /// No description provided for @findSortNear.
  ///
  /// In vi, this message translates to:
  /// **'Gần tôi'**
  String get findSortNear;

  /// No description provided for @findSortPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá'**
  String get findSortPrice;

  /// No description provided for @findSortRating.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá'**
  String get findSortRating;

  /// No description provided for @findNoResult.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ai khớp bộ lọc'**
  String get findNoResult;

  /// No description provided for @findNoResultBody.
  ///
  /// In vi, this message translates to:
  /// **'Thử bỏ bớt bộ lọc hoặc chọn ngày khác.'**
  String get findNoResultBody;

  /// No description provided for @findClear.
  ///
  /// In vi, this message translates to:
  /// **'Xoá bộ lọc'**
  String get findClear;

  /// No description provided for @findFallbackNote.
  ///
  /// In vi, this message translates to:
  /// **'Đang xếp theo điểm cà chua và khoảng cách'**
  String get findFallbackNote;

  /// No description provided for @findLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được danh sách. Kiểm tra mạng rồi thử lại.'**
  String get findLoadError;

  /// No description provided for @findBookDay.
  ///
  /// In vi, this message translates to:
  /// **'Đặt {day}'**
  String findBookDay(String day);

  /// No description provided for @findDateTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày'**
  String get findDateTitle;

  /// No description provided for @findDateClear.
  ///
  /// In vi, this message translates to:
  /// **'Xoá ngày'**
  String get findDateClear;

  /// No description provided for @findDateDone.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get findDateDone;

  /// No description provided for @findServiceTitle.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ'**
  String get findServiceTitle;

  /// No description provided for @findServiceAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả dịch vụ'**
  String get findServiceAll;

  /// No description provided for @findPriceTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ngân sách'**
  String get findPriceTitle;

  /// No description provided for @findPriceAny.
  ///
  /// In vi, this message translates to:
  /// **'Mọi mức giá'**
  String get findPriceAny;

  /// No description provided for @findPriceUnder.
  ///
  /// In vi, this message translates to:
  /// **'Dưới {price}'**
  String findPriceUnder(String price);

  /// No description provided for @findTomatoTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tỷ lệ hài lòng'**
  String get findTomatoTitle;

  /// No description provided for @findRatingAny.
  ///
  /// In vi, this message translates to:
  /// **'Mọi đánh giá'**
  String get findRatingAny;

  /// No description provided for @findTomatoMin.
  ///
  /// In vi, this message translates to:
  /// **'{pct}%+'**
  String findTomatoMin(int pct);

  /// No description provided for @findTomatoChipA11y.
  ///
  /// In vi, this message translates to:
  /// **'Từ {pct}% cà chua'**
  String findTomatoChipA11y(int pct);

  /// No description provided for @profileResponseMinutes.
  ///
  /// In vi, this message translates to:
  /// **'~{minutes} phút'**
  String profileResponseMinutes(int minutes);

  /// No description provided for @profileResponseHours.
  ///
  /// In vi, this message translates to:
  /// **'~{hours} giờ'**
  String profileResponseHours(int hours);

  /// No description provided for @profileTabPortfolio.
  ///
  /// In vi, this message translates to:
  /// **'Portfolio'**
  String get profileTabPortfolio;

  /// No description provided for @profileTabServices.
  ///
  /// In vi, this message translates to:
  /// **'Gói'**
  String get profileTabServices;

  /// No description provided for @profileTabCalendar.
  ///
  /// In vi, this message translates to:
  /// **'Lịch'**
  String get profileTabCalendar;

  /// No description provided for @profileTabReviews.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá'**
  String get profileTabReviews;

  /// No description provided for @profileBook.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch'**
  String get profileBook;

  /// No description provided for @profileBookFrom.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch · từ {price}'**
  String profileBookFrom(String price);

  /// No description provided for @profileNoServices.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia chưa đăng gói'**
  String get profileNoServices;

  /// No description provided for @profileOrdersClosedTag.
  ///
  /// In vi, this message translates to:
  /// **'Chưa nhận đơn'**
  String get profileOrdersClosedTag;

  /// No description provided for @profileOrdersClosedNote.
  ///
  /// In vi, this message translates to:
  /// **'{name} chưa mở nhận đơn nên chưa đặt lịch hay xin báo giá được. Bạn vẫn nhắn hỏi được.'**
  String profileOrdersClosedNote(String name);

  /// No description provided for @profileOrdersClosedButton.
  ///
  /// In vi, this message translates to:
  /// **'Chưa nhận đặt lịch'**
  String get profileOrdersClosedButton;

  /// No description provided for @profileFollow.
  ///
  /// In vi, this message translates to:
  /// **'Theo dõi'**
  String get profileFollow;

  /// No description provided for @profileFollowing.
  ///
  /// In vi, this message translates to:
  /// **'Đang theo dõi'**
  String get profileFollowing;

  /// No description provided for @profileStatReviews.
  ///
  /// In vi, this message translates to:
  /// **'{count} đánh giá'**
  String profileStatReviews(int count);

  /// No description provided for @profileStatNew.
  ///
  /// In vi, this message translates to:
  /// **'Mới'**
  String get profileStatNew;

  /// No description provided for @photographerReviewsNew.
  ///
  /// In vi, this message translates to:
  /// **'Mới · {count} đánh giá'**
  String photographerReviewsNew(int count);

  /// No description provided for @profileStatShoots.
  ///
  /// In vi, this message translates to:
  /// **'buổi chụp'**
  String get profileStatShoots;

  /// No description provided for @profileStatResponse.
  ///
  /// In vi, this message translates to:
  /// **'phản hồi'**
  String get profileStatResponse;

  /// No description provided for @profileStatYears.
  ///
  /// In vi, this message translates to:
  /// **'kinh nghiệm'**
  String get profileStatYears;

  /// No description provided for @profileYearsValue.
  ///
  /// In vi, this message translates to:
  /// **'{years} năm'**
  String profileYearsValue(int years);

  /// No description provided for @profileEquipment.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị: {list}'**
  String profileEquipment(String list);

  /// No description provided for @profileNoPortfolio.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ảnh nào'**
  String get profileNoPortfolio;

  /// No description provided for @profileMorePhotos.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm ảnh'**
  String get profileMorePhotos;

  /// No description provided for @profileSimilar.
  ///
  /// In vi, this message translates to:
  /// **'Thợ ảnh tương tự'**
  String get profileSimilar;

  /// No description provided for @profilePhoto.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh portfolio'**
  String get profilePhoto;

  /// No description provided for @profileEvidenceBadge.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh minh chứng kỹ năng'**
  String get profileEvidenceBadge;

  /// No description provided for @profileNoReviewsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có đánh giá'**
  String get profileNoReviewsTitle;

  /// No description provided for @profileNoReviewsBody.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá hiện ở đây sau những buổi chụp đầu tiên.'**
  String get profileNoReviewsBody;

  /// No description provided for @profileNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy hồ sơ.'**
  String get profileNotFound;

  /// No description provided for @profileNotReadyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ này chưa sẵn sàng'**
  String get profileNotReadyTitle;

  /// No description provided for @profileNotReadyBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia đang hoàn thiện hồ sơ. Quay lại sau nhé.'**
  String get profileNotReadyBody;

  /// No description provided for @profileLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được hồ sơ.'**
  String get profileLoadError;

  /// No description provided for @profileEdit.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa hồ sơ'**
  String get profileEdit;

  /// No description provided for @profileEditIntro.
  ///
  /// In vi, this message translates to:
  /// **'Giới thiệu'**
  String get profileEditIntro;

  /// No description provided for @profileEditPackages.
  ///
  /// In vi, this message translates to:
  /// **'Gói dịch vụ'**
  String get profileEditPackages;

  /// No description provided for @profileEditSkills.
  ///
  /// In vi, this message translates to:
  /// **'Kỹ năng'**
  String get profileEditSkills;

  /// No description provided for @profileEditPhoto.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh đại diện và tên'**
  String get profileEditPhoto;

  /// No description provided for @profileEditContact.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực và liên hệ'**
  String get profileEditContact;

  /// No description provided for @profileSavePhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Lưu nhiếp ảnh gia'**
  String get profileSavePhotographer;

  /// No description provided for @profileSharePhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ hồ sơ'**
  String get profileSharePhotographer;

  /// No description provided for @profileShareCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép liên kết hồ sơ'**
  String get profileShareCopied;

  /// No description provided for @profileMoreOptions.
  ///
  /// In vi, this message translates to:
  /// **'Thêm tuỳ chọn'**
  String get profileMoreOptions;

  /// No description provided for @offlineBanner.
  ///
  /// In vi, this message translates to:
  /// **'Đang xem dữ liệu đã lưu'**
  String get offlineBanner;

  /// No description provided for @settingsSignOutConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có chắc chắn muốn đăng xuất không?'**
  String get settingsSignOutConfirmBody;

  /// No description provided for @settingsSignOutUnsentWalks.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi chưa gửi trên máy này sẽ bị xoá.'**
  String get settingsSignOutUnsentWalks;

  /// No description provided for @settingsSignOutKeep.
  ///
  /// In vi, this message translates to:
  /// **'Ở lại'**
  String get settingsSignOutKeep;

  /// No description provided for @ticketUpcoming.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng ký'**
  String get ticketUpcoming;

  /// No description provided for @ticketPendingPayment.
  ///
  /// In vi, this message translates to:
  /// **'Chờ thanh toán'**
  String get ticketPendingPayment;

  /// No description provided for @ticketPast.
  ///
  /// In vi, this message translates to:
  /// **'Đã qua'**
  String get ticketPast;

  /// No description provided for @ticketCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ'**
  String get ticketCancelled;

  /// No description provided for @ticketCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} vé'**
  String ticketCount(int count);

  /// No description provided for @ticketCodeSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Mã vé {code}'**
  String ticketCodeSemantics(String code);

  /// No description provided for @ticketDirections.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ đường'**
  String get ticketDirections;

  /// No description provided for @ticketAddToCalendar.
  ///
  /// In vi, this message translates to:
  /// **'Thêm vào lịch'**
  String get ticketAddToCalendar;

  /// No description provided for @ticketCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ vé'**
  String get ticketCancel;

  /// No description provided for @ticketPay.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán'**
  String get ticketPay;

  /// No description provided for @badgeChipSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Huy hiệu {name}'**
  String badgeChipSemantics(String name);

  /// No description provided for @badgeSeeAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get badgeSeeAll;

  /// No description provided for @badgeNotEarned.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đạt'**
  String get badgeNotEarned;

  /// No description provided for @badgeEarned.
  ///
  /// In vi, this message translates to:
  /// **'Đã đạt'**
  String get badgeEarned;

  /// No description provided for @badgeNew.
  ///
  /// In vi, this message translates to:
  /// **'Mới'**
  String get badgeNew;

  /// No description provided for @notificationTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo'**
  String get notificationTitle;

  /// No description provided for @notificationUnreadCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} thông báo chưa đọc'**
  String notificationUnreadCount(int count);

  /// No description provided for @notificationMarkRead.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu đã đọc'**
  String get notificationMarkRead;

  /// No description provided for @notificationMuteKind.
  ///
  /// In vi, this message translates to:
  /// **'Tắt loại thông báo này'**
  String get notificationMuteKind;

  /// No description provided for @notificationUnreadPrefix.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đọc'**
  String get notificationUnreadPrefix;

  /// No description provided for @primerEnableNotification.
  ///
  /// In vi, this message translates to:
  /// **'Bật thông báo'**
  String get primerEnableNotification;

  /// No description provided for @primerLater.
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get primerLater;

  /// No description provided for @bookChoosePackage.
  ///
  /// In vi, this message translates to:
  /// **'Chọn gói'**
  String get bookChoosePackage;

  /// No description provided for @bookWith.
  ///
  /// In vi, this message translates to:
  /// **'Đặt với {name}'**
  String bookWith(String name);

  /// No description provided for @bookContinuePrice.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục · {price}'**
  String bookContinuePrice(String price);

  /// No description provided for @bookNoPackages.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia chưa đăng gói'**
  String get bookNoPackages;

  /// No description provided for @bookPriceChanged.
  ///
  /// In vi, this message translates to:
  /// **'Giá gói đã đổi'**
  String get bookPriceChanged;

  /// No description provided for @bookDiscardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ yêu cầu đặt lịch?'**
  String get bookDiscardTitle;

  /// No description provided for @bookDiscard.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ'**
  String get bookDiscard;

  /// No description provided for @bookKeepGoing.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục đặt'**
  String get bookKeepGoing;

  /// No description provided for @bookClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get bookClose;

  /// No description provided for @bookLegendFree.
  ///
  /// In vi, this message translates to:
  /// **'Rảnh'**
  String get bookLegendFree;

  /// No description provided for @bookLegendBooked.
  ///
  /// In vi, this message translates to:
  /// **'Đã đặt'**
  String get bookLegendBooked;

  /// No description provided for @bookLegendPending.
  ///
  /// In vi, this message translates to:
  /// **'Chờ'**
  String get bookLegendPending;

  /// No description provided for @bookWaiting.
  ///
  /// In vi, this message translates to:
  /// **'{n} người đang chờ'**
  String bookWaiting(int n);

  /// No description provided for @bookEndsAt.
  ///
  /// In vi, this message translates to:
  /// **'{start}–{end}'**
  String bookEndsAt(String start, String end);

  /// No description provided for @bookDayTaken.
  ///
  /// In vi, this message translates to:
  /// **'Hôm đó vừa có người đặt'**
  String get bookDayTaken;

  /// No description provided for @bookDayNoSlots.
  ///
  /// In vi, this message translates to:
  /// **'Hôm đó đã hết giờ'**
  String get bookDayNoSlots;

  /// No description provided for @bookPlaceTitle.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm chụp'**
  String get bookPlaceTitle;

  /// No description provided for @bookPlaceHint.
  ///
  /// In vi, this message translates to:
  /// **'Tên địa điểm hoặc khu vực (tối thiểu 3 ký tự)'**
  String get bookPlaceHint;

  /// No description provided for @bookReview.
  ///
  /// In vi, this message translates to:
  /// **'Xem lại'**
  String get bookReview;

  /// No description provided for @bookNote.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú'**
  String get bookNote;

  /// No description provided for @bookNoteHint.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ghi chú cho nhiếp ảnh gia (tuỳ chọn)'**
  String get bookNoteHint;

  /// No description provided for @bookYourPhone.
  ///
  /// In vi, this message translates to:
  /// **'SĐT của bạn'**
  String get bookYourPhone;

  /// No description provided for @bookDepositToday.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán 100%'**
  String get bookDepositToday;

  /// No description provided for @bookPolicy.
  ///
  /// In vi, this message translates to:
  /// **'Tiền được giữ tới khi bạn nhận ảnh, chuyển cho thợ theo 2 mốc. Huỷ trước 48 giờ hoàn 100% số đã trả.'**
  String get bookPolicy;

  /// #430 S04.03: title of the backup photographers card.
  ///
  /// In vi, this message translates to:
  /// **'Thợ dự phòng (tuỳ chọn)'**
  String get bookBackupTitle;

  /// #430 S04.03: how backups work; minutes = bookingQueue.backupAcceptMinutes.
  ///
  /// In vi, this message translates to:
  /// **'Nếu thợ chính không nhận trong {minutes} phút, đơn tự chuyển cho thợ dự phòng. Bạn không phải thanh toán lại.'**
  String bookBackupHint(int minutes);

  /// #430 S04.03: no backup candidate for the day.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thợ dự phòng phù hợp cho ngày này.'**
  String get bookBackupEmpty;

  /// #430 S04.03: shows the candidates past the first three.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm'**
  String get bookBackupMore;

  /// #430 S04.03: backup_unavailable on createBooking.
  ///
  /// In vi, this message translates to:
  /// **'Một thợ dự phòng vừa kín lịch, vui lòng chọn lại.'**
  String get bookBackupUnavailable;

  /// #430 S04.03: a candidate's median response time.
  ///
  /// In vi, this message translates to:
  /// **'Phản hồi ~{minutes} phút'**
  String bookBackupResponse(int minutes);

  /// #430 S04.03: toggle chip of a candidate, not chosen.
  ///
  /// In vi, this message translates to:
  /// **'Chọn'**
  String get bookBackupPick;

  /// #430 S04.03: toggle chip of a chosen candidate.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn'**
  String get bookBackupPicked;

  /// #430 S04.03: screen reader label of a candidate's toggle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn {name} làm thợ dự phòng'**
  String bookBackupPickLabel(String name);

  /// No description provided for @bookPay.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán {amount}'**
  String bookPay(String amount);

  /// No description provided for @payTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán'**
  String get payTitle;

  /// S04.04 (mock): app bar title of the VietQR checkout.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển khoản QR'**
  String get payQrTitle;

  /// S04.04 (mock): countdown pill, time is mm:ss.
  ///
  /// In vi, this message translates to:
  /// **'Còn {time}'**
  String payQrCountdown(String time);

  /// No description provided for @payQrCountdownSemantics.
  ///
  /// In vi, this message translates to:
  /// **'QR còn hiệu lực {minutes} phút {seconds} giây'**
  String payQrCountdownSemantics(int minutes, int seconds);

  /// No description provided for @payQrExpiredPill.
  ///
  /// In vi, this message translates to:
  /// **'Hết hạn'**
  String get payQrExpiredPill;

  /// No description provided for @payQrExpired.
  ///
  /// In vi, this message translates to:
  /// **'QR đã hết hạn'**
  String get payQrExpired;

  /// No description provided for @payQrBank.
  ///
  /// In vi, this message translates to:
  /// **'Ngân hàng'**
  String get payQrBank;

  /// No description provided for @payQrBankNote.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản thu hộ của trung gian thanh toán'**
  String get payQrBankNote;

  /// No description provided for @payQrAccount.
  ///
  /// In vi, this message translates to:
  /// **'Số tài khoản'**
  String get payQrAccount;

  /// No description provided for @payQrContent.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung'**
  String get payQrContent;

  /// No description provided for @payQrCopy.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép'**
  String get payQrCopy;

  /// No description provided for @payQrCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép nội dung chuyển khoản'**
  String get payQrCopied;

  /// No description provided for @payQrHint.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển đúng số tiền và nội dung. Chuyển thiếu, thừa hoặc sau khi QR hết hạn sẽ được hoàn tự động.'**
  String get payQrHint;

  /// No description provided for @payQrNew.
  ///
  /// In vi, this message translates to:
  /// **'Tạo QR mới'**
  String get payQrNew;

  /// No description provided for @payQrOpenBank.
  ///
  /// In vi, this message translates to:
  /// **'Mở app ngân hàng'**
  String get payQrOpenBank;

  /// No description provided for @payQrSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Mã VietQR {amount}, nội dung {code}'**
  String payQrSemantics(String amount, String code);

  /// S04.04 (mock): photographer and package under the amount.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {service}'**
  String payQrWho(String name, String service);

  /// No description provided for @payWalletWaiting.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ xác nhận'**
  String get payWalletWaiting;

  /// No description provided for @payWalletReopen.
  ///
  /// In vi, this message translates to:
  /// **'Mở lại {name}'**
  String payWalletReopen(String name);

  /// No description provided for @fakeTransferTitle.
  ///
  /// In vi, this message translates to:
  /// **'Giả lập chuyển khoản (thử nghiệm)'**
  String get fakeTransferTitle;

  /// No description provided for @fakeTransferExact.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển đúng'**
  String get fakeTransferExact;

  /// No description provided for @fakeTransferUnder.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển thiếu'**
  String get fakeTransferUnder;

  /// No description provided for @fakeTransferOver.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển thừa'**
  String get fakeTransferOver;

  /// No description provided for @fakeTransferWrong.
  ///
  /// In vi, this message translates to:
  /// **'Sai nội dung'**
  String get fakeTransferWrong;

  /// No description provided for @fakeTransferOpen.
  ///
  /// In vi, this message translates to:
  /// **'Giả lập chuyển khoản'**
  String get fakeTransferOpen;

  /// No description provided for @payAwaitingDeposit.
  ///
  /// In vi, this message translates to:
  /// **'Chờ thanh toán'**
  String get payAwaitingDeposit;

  /// No description provided for @payCheckAgain.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra lại'**
  String get payCheckAgain;

  /// No description provided for @payNotYet.
  ///
  /// In vi, this message translates to:
  /// **'Chưa nhận được xác nhận, thử lại sau ít phút'**
  String get payNotYet;

  /// No description provided for @fakePaymentTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cổng thanh toán giả (chỉ để thử)'**
  String get fakePaymentTitle;

  /// No description provided for @fakePaymentSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán thành công'**
  String get fakePaymentSuccess;

  /// No description provided for @fakePaymentCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ'**
  String get fakePaymentCancel;

  /// No description provided for @payRequestSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi yêu cầu'**
  String get payRequestSent;

  /// No description provided for @payReplyIn24h.
  ///
  /// In vi, this message translates to:
  /// **'{name} sẽ trả lời trong 24 giờ'**
  String payReplyIn24h(String name);

  /// No description provided for @escrowNoticeHeld.
  ///
  /// In vi, this message translates to:
  /// **'Đã thanh toán {amount}, tiền được giữ an toàn'**
  String escrowNoticeHeld(String amount);

  /// No description provided for @paySuccessTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi yêu cầu'**
  String get paySuccessTitle;

  /// No description provided for @paySuccessBody.
  ///
  /// In vi, this message translates to:
  /// **'{name} sẽ trả lời trong 24 giờ'**
  String paySuccessBody(String name);

  /// No description provided for @payViewBookings.
  ///
  /// In vi, this message translates to:
  /// **'Xem lịch đặt'**
  String get payViewBookings;

  /// No description provided for @payExpired.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã hết hạn'**
  String get payExpired;

  /// No description provided for @payExpiredTitle.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã hết hạn'**
  String get payExpiredTitle;

  /// No description provided for @payExpiredBody.
  ///
  /// In vi, this message translates to:
  /// **'Chưa nhận được thanh toán nên yêu cầu đã huỷ. Nếu tiền đã bị trừ, ứng dụng tự hoàn lại.'**
  String get payExpiredBody;

  /// No description provided for @payTicketExpiredBody.
  ///
  /// In vi, this message translates to:
  /// **'Chưa nhận được thanh toán nên chỗ giữ đã nhả. Nếu tiền đã bị trừ, ứng dụng tự hoàn lại.'**
  String get payTicketExpiredBody;

  /// No description provided for @payBackToEvent.
  ///
  /// In vi, this message translates to:
  /// **'Về sự kiện'**
  String get payBackToEvent;

  /// No description provided for @payRetry.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lại'**
  String get payRetry;

  /// No description provided for @payBookAgain.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lại'**
  String get payBookAgain;

  /// No description provided for @payGoHome.
  ///
  /// In vi, this message translates to:
  /// **'Về trang chủ'**
  String get payGoHome;

  /// No description provided for @bookMonth.
  ///
  /// In vi, this message translates to:
  /// **'Tháng {m}'**
  String bookMonth(int m);

  /// No description provided for @bookDayLine.
  ///
  /// In vi, this message translates to:
  /// **'{day} · khung {duration}'**
  String bookDayLine(String day, String duration);

  /// No description provided for @bookNoSlots.
  ///
  /// In vi, this message translates to:
  /// **'Hôm đó đã hết giờ'**
  String get bookNoSlots;

  /// No description provided for @bookDayGone.
  ///
  /// In vi, this message translates to:
  /// **'Hôm đó vừa có người đặt, chọn ngày khác'**
  String get bookDayGone;

  /// No description provided for @bookPlaceTooShort.
  ///
  /// In vi, this message translates to:
  /// **'Nhập ít nhất 3 ký tự'**
  String get bookPlaceTooShort;

  /// No description provided for @bookPackageLine.
  ///
  /// In vi, this message translates to:
  /// **'Gói {name}'**
  String bookPackageLine(String name);

  /// No description provided for @bookTryAgain.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã hết hạn, thử lại nhé.'**
  String get bookTryAgain;

  /// No description provided for @bookPaymentsOff.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán chưa mở trên máy chủ này.'**
  String get bookPaymentsOff;

  /// No description provided for @bookNetworkError.
  ///
  /// In vi, this message translates to:
  /// **'Không gửi được. Kiểm tra mạng rồi thử lại.'**
  String get bookNetworkError;

  /// No description provided for @fakePayBody.
  ///
  /// In vi, this message translates to:
  /// **'Bản dùng thử: không có tiền thật nào được trừ.'**
  String get fakePayBody;

  /// No description provided for @actionCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ'**
  String get actionCancel;

  /// No description provided for @actionRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get actionRetry;

  /// No description provided for @timelineSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi & thanh toán'**
  String get timelineSent;

  /// No description provided for @timelineSentDetail.
  ///
  /// In vi, this message translates to:
  /// **'{when} · {amount}'**
  String timelineSentDetail(String when, String amount);

  /// No description provided for @timelineToday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay {time}'**
  String timelineToday(String time);

  /// No description provided for @timelineWaiting.
  ///
  /// In vi, this message translates to:
  /// **'Chờ {name} nhận'**
  String timelineWaiting(String name);

  /// No description provided for @timelineWaitingHint.
  ///
  /// In vi, this message translates to:
  /// **'Thường trong 1 giờ'**
  String get timelineWaitingHint;

  /// #430 S05.02: timeline step 2 subtitle once the booking was forwarded to a backup.
  ///
  /// In vi, this message translates to:
  /// **'Thợ chính không nhận, đơn đã chuyển cho thợ dự phòng'**
  String get timelineWaitingForwarded;

  /// #430 S05.02 customer waiting card: time left until the accept deadline (countdownHours/Minutes/Seconds).
  ///
  /// In vi, this message translates to:
  /// **'Thợ phản hồi trong {time}'**
  String detailWaitingSla(String time);

  /// #430 S05.02 customer waiting card: backups still in the queue.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, other{Nếu không nhận, đơn tự chuyển cho {count} thợ dự phòng.}}'**
  String detailWaitingBackups(int count);

  /// #430 S05.02 customer waiting card: forwardCount > 0.
  ///
  /// In vi, this message translates to:
  /// **'Đơn đã được chuyển cho thợ dự phòng. Bạn không phải thanh toán lại.'**
  String get detailForwarded;

  /// #430 S05.02 customer, declined or expired: title of the job-post fallback card.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thợ nhận đơn'**
  String get detailNoTakerTitle;

  /// #430 S05.02 customer, declined or expired: body of the job-post fallback card.
  ///
  /// In vi, this message translates to:
  /// **'Tiền đã được hoàn 100%. Đăng việc mở để nhiều thợ báo giá.'**
  String get detailNoTakerBody;

  /// #430 S05.02 customer, declined or expired: primary button opening S15.01 prefilled from the booking.
  ///
  /// In vi, this message translates to:
  /// **'Đăng việc mở'**
  String get detailPostJob;

  /// No description provided for @timelineConfirmed.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác nhận'**
  String get timelineConfirmed;

  /// No description provided for @timelineConfirmedHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn tin để chốt chi tiết'**
  String get timelineConfirmedHint;

  /// No description provided for @timelineUpcoming.
  ///
  /// In vi, this message translates to:
  /// **'Sắp tới · {day}'**
  String timelineUpcoming(String day);

  /// No description provided for @timelineUpcomingHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhắc trước 24 giờ'**
  String get timelineUpcomingHint;

  /// No description provided for @timelineShoot.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp'**
  String get timelineShoot;

  /// No description provided for @timelineDelivery.
  ///
  /// In vi, this message translates to:
  /// **'Bàn giao & duyệt ảnh'**
  String get timelineDelivery;

  /// No description provided for @timelineDeliveryWaitCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Chờ {name} gửi ảnh mẫu'**
  String timelineDeliveryWaitCustomer(String name);

  /// No description provided for @timelineDeliveryWaitProvider.
  ///
  /// In vi, this message translates to:
  /// **'Chờ bạn nộp ảnh mẫu và link ảnh gốc'**
  String get timelineDeliveryWaitProvider;

  /// No description provided for @timelineDeliveryReviewCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Vòng {round} · chờ bạn duyệt'**
  String timelineDeliveryReviewCustomer(int round);

  /// No description provided for @timelineDeliveryReviewProvider.
  ///
  /// In vi, this message translates to:
  /// **'Vòng {round} · chờ khách duyệt'**
  String timelineDeliveryReviewProvider(int round);

  /// No description provided for @timelineDeliveryRevisingCustomer.
  ///
  /// In vi, this message translates to:
  /// **'{name} đang chỉnh sửa vòng {round}'**
  String timelineDeliveryRevisingCustomer(String name, int round);

  /// No description provided for @timelineDeliveryRevisingProvider.
  ///
  /// In vi, this message translates to:
  /// **'Khách muốn chỉnh sửa vòng {round}'**
  String timelineDeliveryRevisingProvider(int round);

  /// No description provided for @timelineDeliveryApproved.
  ///
  /// In vi, this message translates to:
  /// **'Đã đồng ý ảnh · {when}'**
  String timelineDeliveryApproved(String when);

  /// No description provided for @timelineCheck.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra bộ ảnh gốc trong 48 giờ'**
  String get timelineCheck;

  /// No description provided for @timelineDone.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thành'**
  String get timelineDone;

  /// No description provided for @timelinePayAtShoot.
  ///
  /// In vi, this message translates to:
  /// **'Trả {amount} tại chỗ'**
  String timelinePayAtShoot(String amount);

  /// No description provided for @timelineReview.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá & chia sẻ ảnh'**
  String get timelineReview;

  /// No description provided for @timelineDeclined.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối'**
  String get timelineDeclined;

  /// No description provided for @timelineExpired.
  ///
  /// In vi, this message translates to:
  /// **'Hết hạn, đã hoàn tiền'**
  String get timelineExpired;

  /// No description provided for @timelineCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ · hoàn {amount}'**
  String timelineCancelled(String amount);

  /// No description provided for @countdownHours.
  ///
  /// In vi, this message translates to:
  /// **'{n} giờ'**
  String countdownHours(int n);

  /// No description provided for @countdownMinutes.
  ///
  /// In vi, this message translates to:
  /// **'{n} phút'**
  String countdownMinutes(int n);

  /// No description provided for @countdownSeconds.
  ///
  /// In vi, this message translates to:
  /// **'{n} giây'**
  String countdownSeconds(int n);

  /// No description provided for @detailTitle.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp #{code}'**
  String detailTitle(String code);

  /// No description provided for @detailPaidToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã thanh toán {amount}, tiền được giữ an toàn.'**
  String detailPaidToast(String amount);

  /// No description provided for @escrowNoticeHeldPhotographer.
  ///
  /// In vi, this message translates to:
  /// **'{amount} đang được giữ, chuyển cho bạn theo 2 mốc'**
  String escrowNoticeHeldPhotographer(String amount);

  /// No description provided for @detailMessage.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn tin'**
  String get detailMessage;

  /// No description provided for @detailMore.
  ///
  /// In vi, this message translates to:
  /// **'Thêm thao tác'**
  String get detailMore;

  /// No description provided for @detailReschedule.
  ///
  /// In vi, this message translates to:
  /// **'Đổi lịch'**
  String get detailReschedule;

  /// No description provided for @detailDirections.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ đường'**
  String get detailDirections;

  /// No description provided for @detailCancelCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ yêu cầu · hoàn {pct}%'**
  String detailCancelCustomer(int pct);

  /// No description provided for @detailCancelPhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ buổi chụp'**
  String get detailCancelPhotographer;

  /// No description provided for @detailAccept.
  ///
  /// In vi, this message translates to:
  /// **'Nhận · còn {time}'**
  String detailAccept(String time);

  /// No description provided for @detailAcceptNow.
  ///
  /// In vi, this message translates to:
  /// **'Nhận'**
  String get detailAcceptNow;

  /// No description provided for @detailDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get detailDecline;

  /// No description provided for @detailComplete.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thành'**
  String get detailComplete;

  /// No description provided for @detailMarkShot.
  ///
  /// In vi, this message translates to:
  /// **'Đã chụp xong'**
  String get detailMarkShot;

  /// No description provided for @detailDeliver.
  ///
  /// In vi, this message translates to:
  /// **'Nộp bàn giao'**
  String get detailDeliver;

  /// No description provided for @detailDeliverRound.
  ///
  /// In vi, this message translates to:
  /// **'Nộp vòng {round}'**
  String detailDeliverRound(int round);

  /// No description provided for @detailViewDelivery.
  ///
  /// In vi, this message translates to:
  /// **'Xem bàn giao'**
  String get detailViewDelivery;

  /// No description provided for @detailRevisionCard.
  ///
  /// In vi, this message translates to:
  /// **'Khách muốn chỉnh sửa vòng {round}'**
  String detailRevisionCard(int round);

  /// No description provided for @detailWaitingApproval.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi vòng {round} · chờ khách duyệt'**
  String detailWaitingApproval(int round);

  /// No description provided for @detailApprovedProvider.
  ///
  /// In vi, this message translates to:
  /// **'Khách đã đồng ý ảnh; tiền chuyển sau 48 giờ kiểm tra'**
  String get detailApprovedProvider;

  /// No description provided for @detailExtraRoundTitle.
  ///
  /// In vi, this message translates to:
  /// **'{name} xin thêm 1 vòng sửa'**
  String detailExtraRoundTitle(String name);

  /// No description provided for @detailExtraRoundUsed.
  ///
  /// In vi, this message translates to:
  /// **'Đã dùng hết {total} lượt sửa miễn phí của gói.'**
  String detailExtraRoundUsed(int total);

  /// No description provided for @detailExtraGrant.
  ///
  /// In vi, this message translates to:
  /// **'Cho thêm 1 vòng'**
  String get detailExtraGrant;

  /// No description provided for @detailExtraDecline.
  ///
  /// In vi, this message translates to:
  /// **'Không thêm'**
  String get detailExtraDecline;

  /// No description provided for @detailExtraDeclineTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không thêm vòng sửa?'**
  String get detailExtraDeclineTitle;

  /// No description provided for @detailExtraDeclineBody.
  ///
  /// In vi, this message translates to:
  /// **'{name} vẫn đồng ý ảnh được, hoặc mở khiếu nại.'**
  String detailExtraDeclineBody(String name);

  /// No description provided for @detailExtraGranted.
  ///
  /// In vi, this message translates to:
  /// **'Đã cho thêm 1 vòng sửa'**
  String get detailExtraGranted;

  /// No description provided for @detailExtraDeclined.
  ///
  /// In vi, this message translates to:
  /// **'Đã báo khách là không thêm vòng'**
  String get detailExtraDeclined;

  /// No description provided for @detailBookAgain.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lại'**
  String get detailBookAgain;

  /// No description provided for @detailReview.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá'**
  String get detailReview;

  /// No description provided for @detailViewReview.
  ///
  /// In vi, this message translates to:
  /// **'Xem đánh giá'**
  String get detailViewReview;

  /// No description provided for @detailNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy buổi chụp'**
  String get detailNotFound;

  /// No description provided for @detailNotFoundBody.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp này không còn hoặc không thuộc tài khoản của bạn.'**
  String get detailNotFoundBody;

  /// No description provided for @detailGoHome.
  ///
  /// In vi, this message translates to:
  /// **'Về trang chủ'**
  String get detailGoHome;

  /// No description provided for @detailYou.
  ///
  /// In vi, this message translates to:
  /// **'bạn'**
  String get detailYou;

  /// No description provided for @detailErrorExpired.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã hết hạn'**
  String get detailErrorExpired;

  /// No description provided for @detailErrorNotEligible.
  ///
  /// In vi, this message translates to:
  /// **'Không còn thực hiện được thao tác này'**
  String get detailErrorNotEligible;

  /// No description provided for @detailErrorConflict.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp vừa thay đổi, đã tải lại'**
  String get detailErrorConflict;

  /// No description provided for @detailErrorNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Không gửi được. Thử lại nhé.'**
  String get detailErrorNetwork;

  /// No description provided for @cancelTitle.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ buổi chụp?'**
  String get cancelTitle;

  /// No description provided for @cancelTitlePhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ buổi chụp với {name}?'**
  String cancelTitlePhotographer(String name);

  /// No description provided for @cancelKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lịch'**
  String get cancelKeep;

  /// No description provided for @cancelConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ buổi chụp'**
  String get cancelConfirm;

  /// No description provided for @declineTitle.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối yêu cầu của {name}?'**
  String declineTitle(String name);

  /// No description provided for @declineBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get declineBack;

  /// No description provided for @declineConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get declineConfirm;

  /// No description provided for @cancelRow100.
  ///
  /// In vi, this message translates to:
  /// **'Trước {when} hơn 48 giờ'**
  String cancelRow100(String when);

  /// No description provided for @cancelRow50.
  ///
  /// In vi, this message translates to:
  /// **'Trong 24–48 giờ'**
  String get cancelRow50;

  /// No description provided for @cancelRow0.
  ///
  /// In vi, this message translates to:
  /// **'Dưới 24 giờ'**
  String get cancelRow0;

  /// No description provided for @cancelRefund100.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn 100%'**
  String get cancelRefund100;

  /// No description provided for @cancelRefund50.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn 50%'**
  String get cancelRefund50;

  /// No description provided for @cancelRefund0.
  ///
  /// In vi, this message translates to:
  /// **'Không hoàn'**
  String get cancelRefund0;

  /// No description provided for @cancelYouGetBack.
  ///
  /// In vi, this message translates to:
  /// **'Bạn sẽ nhận lại'**
  String get cancelYouGetBack;

  /// No description provided for @cancelReasonPlans.
  ///
  /// In vi, this message translates to:
  /// **'Đổi kế hoạch'**
  String get cancelReasonPlans;

  /// No description provided for @cancelReasonFound.
  ///
  /// In vi, this message translates to:
  /// **'Tìm được thợ khác'**
  String get cancelReasonFound;

  /// No description provided for @cancelReasonOther.
  ///
  /// In vi, this message translates to:
  /// **'Lý do khác'**
  String get cancelReasonOther;

  /// No description provided for @cancelRefundPhotographer.
  ///
  /// In vi, this message translates to:
  /// **'{name} được hoàn 100%'**
  String cancelRefundPhotographer(String name);

  /// No description provided for @cancelReasonSick.
  ///
  /// In vi, this message translates to:
  /// **'Ốm/việc gấp'**
  String get cancelReasonSick;

  /// No description provided for @cancelReasonGear.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị gặp sự cố'**
  String get cancelReasonGear;

  /// No description provided for @cancelDoneToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ. Hoàn {amount} trong 3–5 ngày'**
  String cancelDoneToast(String amount);

  /// No description provided for @cancelDoneNoRefund.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ buổi chụp'**
  String get cancelDoneNoRefund;

  /// No description provided for @cancelDonePhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ. {name} được hoàn 100%'**
  String cancelDonePhotographer(String name);

  /// No description provided for @bookingsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch'**
  String get bookingsTitle;

  /// No description provided for @bookingsUpcoming.
  ///
  /// In vi, this message translates to:
  /// **'Sắp tới'**
  String get bookingsUpcoming;

  /// No description provided for @bookingsPending.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ'**
  String get bookingsPending;

  /// No description provided for @bookingsDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã xong'**
  String get bookingsDone;

  /// No description provided for @bookingsReview.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá'**
  String get bookingsReview;

  /// No description provided for @bookingsDirections.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ đường'**
  String get bookingsDirections;

  /// No description provided for @bookingsMessage.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn tin'**
  String get bookingsMessage;

  /// No description provided for @bookingsChats.
  ///
  /// In vi, this message translates to:
  /// **'Tin nhắn'**
  String get bookingsChats;

  /// No description provided for @bookingsEmptyUpcoming.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có buổi chụp sắp tới'**
  String get bookingsEmptyUpcoming;

  /// No description provided for @bookingsEmptyUpcomingBody.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp đã được nhận sẽ hiện ở đây.'**
  String get bookingsEmptyUpcomingBody;

  /// No description provided for @bookingsFindPhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Tìm nhiếp ảnh gia'**
  String get bookingsFindPhotographer;

  /// No description provided for @bookingsEmptyPending.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có yêu cầu chờ'**
  String get bookingsEmptyPending;

  /// No description provided for @bookingsEmptyPendingBody.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã thanh toán, đang chờ nhiếp ảnh gia nhận sẽ hiện ở đây.'**
  String get bookingsEmptyPendingBody;

  /// No description provided for @bookingsEmptyDone.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có buổi nào xong'**
  String get bookingsEmptyDone;

  /// No description provided for @bookingsEmptyDoneBody.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp đã hoàn thành, đã huỷ hoặc bị từ chối sẽ hiện ở đây.'**
  String get bookingsEmptyDoneBody;

  /// No description provided for @workTitle.
  ///
  /// In vi, this message translates to:
  /// **'Công việc'**
  String get workTitle;

  /// No description provided for @workDateTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thứ {weekday}, {date}'**
  String workDateTitle(int weekday, String date);

  /// No description provided for @workDateTitleSunday.
  ///
  /// In vi, this message translates to:
  /// **'Chủ nhật, {date}'**
  String workDateTitleSunday(String date);

  /// No description provided for @workToday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay'**
  String get workToday;

  /// No description provided for @workRequests.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu mới'**
  String get workRequests;

  /// No description provided for @workAccept.
  ///
  /// In vi, this message translates to:
  /// **'Nhận'**
  String get workAccept;

  /// No description provided for @workAcceptIn.
  ///
  /// In vi, this message translates to:
  /// **'Nhận · còn {time}'**
  String workAcceptIn(String time);

  /// No description provided for @workDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get workDecline;

  /// No description provided for @workMessage.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn tin'**
  String get workMessage;

  /// No description provided for @workDirections.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ đường'**
  String get workDirections;

  /// No description provided for @workMonth.
  ///
  /// In vi, this message translates to:
  /// **'Tháng này'**
  String get workMonth;

  /// No description provided for @workHeld.
  ///
  /// In vi, this message translates to:
  /// **'Đang giữ'**
  String get workHeld;

  /// No description provided for @workUpcoming.
  ///
  /// In vi, this message translates to:
  /// **'Buổi sắp tới'**
  String get workUpcoming;

  /// No description provided for @workToDeliver.
  ///
  /// In vi, this message translates to:
  /// **'Chờ bàn giao'**
  String get workToDeliver;

  /// No description provided for @workToDeliverShot.
  ///
  /// In vi, this message translates to:
  /// **'{day} · đã chụp'**
  String workToDeliverShot(String day);

  /// No description provided for @workToDeliverRevision.
  ///
  /// In vi, this message translates to:
  /// **'Vòng {round} · khách muốn chỉnh sửa'**
  String workToDeliverRevision(int round);

  /// No description provided for @workToDeliverExtra.
  ///
  /// In vi, this message translates to:
  /// **'Khách xin thêm 1 vòng'**
  String get workToDeliverExtra;

  /// No description provided for @workNoRequests.
  ///
  /// In vi, this message translates to:
  /// **'Không có yêu cầu mới'**
  String get workNoRequests;

  /// No description provided for @workRequestMeta.
  ///
  /// In vi, this message translates to:
  /// **'{service} · {when} · {place}'**
  String workRequestMeta(String service, String when, String place);

  /// No description provided for @workDepositPaid.
  ///
  /// In vi, this message translates to:
  /// **'đã trả {amount}'**
  String workDepositPaid(String amount);

  /// No description provided for @workRequestNote.
  ///
  /// In vi, this message translates to:
  /// **'“{note}” · {deposit}'**
  String workRequestNote(String note, String deposit);

  /// No description provided for @workRequestExpired.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu {name} đã hết hạn, đã hoàn tiền'**
  String workRequestExpired(String name);

  /// No description provided for @workEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp tiếp theo bắt đầu từ đây'**
  String get workEmptyTitle;

  /// No description provided for @workEmptyBodyPortfolio.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ có 6 ảnh và 1 gói được đặt nhiều gấp 3 lần. Bạn đang có {n} ảnh.'**
  String workEmptyBodyPortfolio(int n);

  /// No description provided for @workEmptyAddPhotos.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh vào portfolio'**
  String get workEmptyAddPhotos;

  /// No description provided for @workEmptyBodyPackage.
  ///
  /// In vi, this message translates to:
  /// **'Khách đặt lịch theo gói. Thêm một gói để nhận yêu cầu đầu tiên.'**
  String get workEmptyBodyPackage;

  /// No description provided for @workEmptyAddPackage.
  ///
  /// In vi, this message translates to:
  /// **'Thêm gói'**
  String get workEmptyAddPackage;

  /// No description provided for @workEmptyBodySkills.
  ///
  /// In vi, this message translates to:
  /// **'Kỹ năng càng đầy đủ, hồ sơ càng được gợi ý cho đúng khách.'**
  String get workEmptyBodySkills;

  /// No description provided for @workEmptySkills.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thiện kỹ năng'**
  String get workEmptySkills;

  /// No description provided for @workEmptyBodyShare.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ đã sẵn sàng. Chia sẻ để khách quen tìm và đặt bạn.'**
  String get workEmptyBodyShare;

  /// No description provided for @workEmptyShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ hồ sơ'**
  String get workEmptyShare;

  /// No description provided for @workAssignedBy.
  ///
  /// In vi, this message translates to:
  /// **'Giao bởi {studio}'**
  String workAssignedBy(String studio);

  /// No description provided for @workClosedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở nhận đơn để khách đặt được bạn'**
  String get workClosedTitle;

  /// No description provided for @workClosedBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn vẫn đăng portfolio, tạo gói và trò chuyện. Khách chỉ đặt lịch và xin báo giá sau khi bạn xác minh: số điện thoại, phí xác minh, danh tính và quy định nhận việc.'**
  String get workClosedBody;

  /// No description provided for @workClosedNote.
  ///
  /// In vi, this message translates to:
  /// **'Staff duyệt trong 24 giờ sau khi bạn gửi'**
  String get workClosedNote;

  /// No description provided for @workClosedStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu nhận đơn'**
  String get workClosedStart;

  /// No description provided for @declineReasonBusy.
  ///
  /// In vi, this message translates to:
  /// **'Kín lịch hôm đó'**
  String get declineReasonBusy;

  /// No description provided for @declineReasonArea.
  ///
  /// In vi, this message translates to:
  /// **'Ngoài khu vực phục vụ'**
  String get declineReasonArea;

  /// No description provided for @declineReasonService.
  ///
  /// In vi, this message translates to:
  /// **'Gói không phù hợp nhu cầu'**
  String get declineReasonService;

  /// No description provided for @declineReasonOther.
  ///
  /// In vi, this message translates to:
  /// **'Lý do khác'**
  String get declineReasonOther;

  /// No description provided for @declineRefundNote.
  ///
  /// In vi, this message translates to:
  /// **'{name} được hoàn 100% ({amount}) và nhận lý do này.'**
  String declineRefundNote(String name, String amount);

  /// No description provided for @declineDoneToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối. {name} được hoàn 100%.'**
  String declineDoneToast(String name);

  /// No description provided for @chatInput.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tin nhắn…'**
  String get chatInput;

  /// No description provided for @chatSendLocation.
  ///
  /// In vi, this message translates to:
  /// **'Gửi vị trí'**
  String get chatSendLocation;

  /// No description provided for @chatSendRef.
  ///
  /// In vi, this message translates to:
  /// **'Gửi ảnh tham khảo'**
  String get chatSendRef;

  /// No description provided for @chatReschedule.
  ///
  /// In vi, this message translates to:
  /// **'Đổi lịch'**
  String get chatReschedule;

  /// No description provided for @chatConfirmPlace.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận địa điểm'**
  String get chatConfirmPlace;

  /// No description provided for @chatConfirmPlaceText.
  ///
  /// In vi, this message translates to:
  /// **'Chốt địa điểm: {place}'**
  String chatConfirmPlaceText(String place);

  /// No description provided for @chatSendFailed.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại'**
  String get chatSendFailed;

  /// No description provided for @chatInquiryCap.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã gửi 3 tin. Chờ {name} trả lời để nhắn tiếp.'**
  String chatInquiryCap(String name);

  /// No description provided for @chatReadOnly.
  ///
  /// In vi, this message translates to:
  /// **'Cuộc trò chuyện chỉ còn để đọc.'**
  String get chatReadOnly;

  /// No description provided for @chatClosed.
  ///
  /// In vi, this message translates to:
  /// **'Cuộc trò chuyện đã đóng. Gửi tin để mở lại.'**
  String get chatClosed;

  /// No description provided for @chatNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy cuộc trò chuyện'**
  String get chatNotFound;

  /// No description provided for @chatMe.
  ///
  /// In vi, this message translates to:
  /// **'Tôi'**
  String get chatMe;

  /// No description provided for @chatViewProfile.
  ///
  /// In vi, this message translates to:
  /// **'Xem hồ sơ'**
  String get chatViewProfile;

  /// No description provided for @chatInquiriesOff.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia đang tạm tắt nhận tin hỏi trước.'**
  String get chatInquiriesOff;

  /// No description provided for @chatOffline.
  ///
  /// In vi, this message translates to:
  /// **'Không có kết nối. Bạn vẫn xem được tin cũ.'**
  String get chatOffline;

  /// No description provided for @chatLocationOf.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí của {name}'**
  String chatLocationOf(String name);

  /// No description provided for @chatLocationDenied.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lấy vị trí. Vui lòng cấp quyền vị trí.'**
  String get chatLocationDenied;

  /// No description provided for @chatSysRequested.
  ///
  /// In vi, this message translates to:
  /// **'Đã thanh toán. Chờ nhiếp ảnh gia nhận trong 24 giờ.'**
  String get chatSysRequested;

  /// No description provided for @chatSysAccepted.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia đã nhận buổi chụp.'**
  String get chatSysAccepted;

  /// No description provided for @chatSysDeclined.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia đã từ chối yêu cầu.'**
  String get chatSysDeclined;

  /// No description provided for @chatSysExpired.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã hết hạn.'**
  String get chatSysExpired;

  /// No description provided for @chatSysCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp đã huỷ.'**
  String get chatSysCancelled;

  /// No description provided for @chatSysCompleted.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp đã hoàn thành.'**
  String get chatSysCompleted;

  /// No description provided for @chatRescheduleProposal.
  ///
  /// In vi, this message translates to:
  /// **'Đề nghị đổi sang {day} {start}–{end}'**
  String chatRescheduleProposal(String day, String start, String end);

  /// No description provided for @chatRescheduleAccept.
  ///
  /// In vi, this message translates to:
  /// **'Chấp nhận'**
  String get chatRescheduleAccept;

  /// No description provided for @chatRescheduleDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get chatRescheduleDecline;

  /// No description provided for @chatRescheduleDeclineTitle.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối đề nghị đổi lịch?'**
  String get chatRescheduleDeclineTitle;

  /// No description provided for @chatRescheduleAccepted.
  ///
  /// In vi, this message translates to:
  /// **'Đã đổi lịch thành công'**
  String get chatRescheduleAccepted;

  /// No description provided for @chatRescheduleDeclined.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối đổi lịch'**
  String get chatRescheduleDeclined;

  /// No description provided for @chatRescheduleExpired.
  ///
  /// In vi, this message translates to:
  /// **'Đề nghị đổi lịch đã hết hạn'**
  String get chatRescheduleExpired;

  /// No description provided for @chatDayTaken.
  ///
  /// In vi, this message translates to:
  /// **'Ngày này đã kín'**
  String get chatDayTaken;

  /// No description provided for @chatViewBooking.
  ///
  /// In vi, this message translates to:
  /// **'Xem buổi chụp'**
  String get chatViewBooking;

  /// No description provided for @chatPhoto.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh'**
  String get chatPhoto;

  /// No description provided for @chatLocation.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí'**
  String get chatLocation;

  /// No description provided for @chatsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tin nhắn'**
  String get chatsTitle;

  /// No description provided for @chatsEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có cuộc trò chuyện nào'**
  String get chatsEmptyTitle;

  /// No description provided for @chatsEmptyAction.
  ///
  /// In vi, this message translates to:
  /// **'Tìm nhiếp ảnh gia'**
  String get chatsEmptyAction;

  /// No description provided for @chatsYouPrefix.
  ///
  /// In vi, this message translates to:
  /// **'Bạn: {text}'**
  String chatsYouPrefix(String text);

  /// No description provided for @inquiryNotEligible.
  ///
  /// In vi, this message translates to:
  /// **'{name} chưa nhận tin hỏi trước'**
  String inquiryNotEligible(String name);

  /// No description provided for @providerArtist.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia'**
  String get providerArtist;

  /// No description provided for @providerStudio.
  ///
  /// In vi, this message translates to:
  /// **'Studio'**
  String get providerStudio;

  /// No description provided for @providerArtistMark.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia đã duyệt'**
  String get providerArtistMark;

  /// No description provided for @providerStudioMark.
  ///
  /// In vi, this message translates to:
  /// **'Studio đã xác minh'**
  String get providerStudioMark;

  /// No description provided for @providerArtistAwards.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia · {n} giải'**
  String providerArtistAwards(int n);

  /// No description provided for @providerAwardsCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} giải'**
  String providerAwardsCount(int n);

  /// No description provided for @providerStudioDistrict.
  ///
  /// In vi, this message translates to:
  /// **'Studio · {district}'**
  String providerStudioDistrict(String district);

  /// No description provided for @albumEmptyNote.
  ///
  /// In vi, this message translates to:
  /// **'Trống · chưa hiện công khai'**
  String get albumEmptyNote;

  /// No description provided for @portfolioViewAlbums.
  ///
  /// In vi, this message translates to:
  /// **'Album'**
  String get portfolioViewAlbums;

  /// No description provided for @portfolioViewTimeline.
  ///
  /// In vi, this message translates to:
  /// **'Dòng thời gian'**
  String get portfolioViewTimeline;

  /// No description provided for @reorderPosition.
  ///
  /// In vi, this message translates to:
  /// **'{index} trên {count}'**
  String reorderPosition(int index, int count);

  /// No description provided for @reorderMoveUp.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển lên'**
  String get reorderMoveUp;

  /// No description provided for @reorderMoveDown.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển xuống'**
  String get reorderMoveDown;

  /// No description provided for @reorderMoveTop.
  ///
  /// In vi, this message translates to:
  /// **'Lên đầu'**
  String get reorderMoveTop;

  /// No description provided for @reorderMoveBottom.
  ///
  /// In vi, this message translates to:
  /// **'Xuống cuối'**
  String get reorderMoveBottom;

  /// No description provided for @reorderMenu.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác với mục này'**
  String get reorderMenu;

  /// No description provided for @reorderHandle.
  ///
  /// In vi, this message translates to:
  /// **'Giữ để kéo sắp xếp'**
  String get reorderHandle;

  /// No description provided for @postPickSelectedOrder.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn, thứ {n}'**
  String postPickSelectedOrder(int n);

  /// No description provided for @postPickPosition.
  ///
  /// In vi, this message translates to:
  /// **'Bài {index} trên {count}'**
  String postPickPosition(int index, int count);

  /// No description provided for @albumPhotoCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} ảnh'**
  String albumPhotoCount(int n);

  /// No description provided for @postPickInAlbum.
  ///
  /// In vi, this message translates to:
  /// **'Đang ở album {album}'**
  String postPickInAlbum(String album);

  /// No description provided for @awardResultGold.
  ///
  /// In vi, this message translates to:
  /// **'Huy chương Vàng'**
  String get awardResultGold;

  /// No description provided for @awardResultSilver.
  ///
  /// In vi, this message translates to:
  /// **'Huy chương Bạc'**
  String get awardResultSilver;

  /// No description provided for @awardResultBronze.
  ///
  /// In vi, this message translates to:
  /// **'Huy chương Đồng'**
  String get awardResultBronze;

  /// No description provided for @awardResultHonorable.
  ///
  /// In vi, this message translates to:
  /// **'Giải Khuyến khích'**
  String get awardResultHonorable;

  /// No description provided for @awardResultFinalist.
  ///
  /// In vi, this message translates to:
  /// **'Top / Chung kết'**
  String get awardResultFinalist;

  /// No description provided for @awardResultExhibited.
  ///
  /// In vi, this message translates to:
  /// **'Chọn triển lãm'**
  String get awardResultExhibited;

  /// No description provided for @awardShortGold.
  ///
  /// In vi, this message translates to:
  /// **'Vàng / Nhất'**
  String get awardShortGold;

  /// No description provided for @awardShortSilver.
  ///
  /// In vi, this message translates to:
  /// **'Bạc / Nhì'**
  String get awardShortSilver;

  /// No description provided for @awardShortBronze.
  ///
  /// In vi, this message translates to:
  /// **'Đồng / Ba'**
  String get awardShortBronze;

  /// No description provided for @awardShortHonorable.
  ///
  /// In vi, this message translates to:
  /// **'Khuyến khích'**
  String get awardShortHonorable;

  /// No description provided for @awardShortFinalist.
  ///
  /// In vi, this message translates to:
  /// **'Top / Chung kết'**
  String get awardShortFinalist;

  /// No description provided for @awardShortExhibited.
  ///
  /// In vi, this message translates to:
  /// **'Chọn triển lãm'**
  String get awardShortExhibited;

  /// No description provided for @awardPending.
  ///
  /// In vi, this message translates to:
  /// **'Chờ duyệt'**
  String get awardPending;

  /// No description provided for @awardApproved.
  ///
  /// In vi, this message translates to:
  /// **'Đã duyệt'**
  String get awardApproved;

  /// No description provided for @awardNeedsInfo.
  ///
  /// In vi, this message translates to:
  /// **'Bổ sung'**
  String get awardNeedsInfo;

  /// No description provided for @awardRejected.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get awardRejected;

  /// No description provided for @awardRevoked.
  ///
  /// In vi, this message translates to:
  /// **'Đã thu hồi'**
  String get awardRevoked;

  /// No description provided for @awardChipSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Giải thưởng: {title}, {subtitle}'**
  String awardChipSemantics(String title, String subtitle);

  /// No description provided for @awardRowSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Giải thưởng: {title}, {subtitle}, trạng thái {status}'**
  String awardRowSemantics(String title, String subtitle, String status);

  /// No description provided for @reviewTitle.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp thế nào?'**
  String get reviewTitle;

  /// No description provided for @reviewText.
  ///
  /// In vi, this message translates to:
  /// **'Nhận xét'**
  String get reviewText;

  /// No description provided for @reviewTomato.
  ///
  /// In vi, this message translates to:
  /// **'Hài lòng'**
  String get reviewTomato;

  /// No description provided for @reviewBrick.
  ///
  /// In vi, this message translates to:
  /// **'Chưa hài lòng'**
  String get reviewBrick;

  /// No description provided for @reviewBrickShort.
  ///
  /// In vi, this message translates to:
  /// **'Chưa ưng'**
  String get reviewBrickShort;

  /// No description provided for @reviewHits.
  ///
  /// In vi, this message translates to:
  /// **'×{n}'**
  String reviewHits(int n);

  /// No description provided for @reviewTomatoLevel1.
  ///
  /// In vi, this message translates to:
  /// **'Ổn'**
  String get reviewTomatoLevel1;

  /// No description provided for @reviewTomatoLevel2.
  ///
  /// In vi, this message translates to:
  /// **'Hài lòng'**
  String get reviewTomatoLevel2;

  /// No description provided for @reviewTomatoLevel3.
  ///
  /// In vi, this message translates to:
  /// **'Rất hài lòng'**
  String get reviewTomatoLevel3;

  /// No description provided for @reviewTomatoLevel4.
  ///
  /// In vi, this message translates to:
  /// **'Tuyệt vời!'**
  String get reviewTomatoLevel4;

  /// No description provided for @reviewBrickLevel1.
  ///
  /// In vi, this message translates to:
  /// **'Hơi tiếc'**
  String get reviewBrickLevel1;

  /// No description provided for @reviewBrickLevel2.
  ///
  /// In vi, this message translates to:
  /// **'Chưa ưng'**
  String get reviewBrickLevel2;

  /// No description provided for @reviewBrickLevel3.
  ///
  /// In vi, this message translates to:
  /// **'Thất vọng'**
  String get reviewBrickLevel3;

  /// No description provided for @reviewBrickLevel4.
  ///
  /// In vi, this message translates to:
  /// **'Rất thất vọng'**
  String get reviewBrickLevel4;

  /// No description provided for @reviewReset.
  ///
  /// In vi, this message translates to:
  /// **'Làm lại'**
  String get reviewReset;

  /// No description provided for @reviewTapMore.
  ///
  /// In vi, this message translates to:
  /// **'Chạm tiếp để tăng mức độ, tối đa 10'**
  String get reviewTapMore;

  /// No description provided for @reviewPadLabel.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá buổi chụp'**
  String get reviewPadLabel;

  /// No description provided for @reviewA11yTomato.
  ///
  /// In vi, this message translates to:
  /// **'Ném cà chua, {n} trên 10'**
  String reviewA11yTomato(int n);

  /// No description provided for @reviewA11yBrick.
  ///
  /// In vi, this message translates to:
  /// **'Ném gạch, {n} trên 10'**
  String reviewA11yBrick(int n);

  /// No description provided for @reviewsRatioCounts.
  ///
  /// In vi, this message translates to:
  /// **'{tomato} cà chua · {brick} gạch · {count} đánh giá'**
  String reviewsRatioCounts(int tomato, int brick, int count);

  /// No description provided for @reviewsRatioSemantics.
  ///
  /// In vi, this message translates to:
  /// **'{tomato} cà chua, {brick} gạch'**
  String reviewsRatioSemantics(int tomato, int brick);

  /// No description provided for @tomatoPctA11y.
  ///
  /// In vi, this message translates to:
  /// **'{pct}% cà chua'**
  String tomatoPctA11y(int pct);

  /// No description provided for @tomatoPctCountA11y.
  ///
  /// In vi, this message translates to:
  /// **'{pct}% cà chua, {count} đánh giá'**
  String tomatoPctCountA11y(int pct, int count);

  /// No description provided for @verdictBadgeTomato.
  ///
  /// In vi, this message translates to:
  /// **'Cà chua, {n} trên 10'**
  String verdictBadgeTomato(int n);

  /// No description provided for @verdictBadgeBrick.
  ///
  /// In vi, this message translates to:
  /// **'Gạch, {n} trên 10'**
  String verdictBadgeBrick(int n);

  /// No description provided for @reviewTextHintTomato.
  ///
  /// In vi, this message translates to:
  /// **'Điều bạn thích nhất ở buổi chụp'**
  String get reviewTextHintTomato;

  /// No description provided for @reviewTextHintBrick.
  ///
  /// In vi, this message translates to:
  /// **'Kể rõ điều chưa ổn để thợ cải thiện'**
  String get reviewTextHintBrick;

  /// No description provided for @reviewReasonsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Điều gì chưa ổn?'**
  String get reviewReasonsTitle;

  /// No description provided for @reviewReasonsMin.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ít nhất 1'**
  String get reviewReasonsMin;

  /// No description provided for @reviewReasonLate.
  ///
  /// In vi, this message translates to:
  /// **'Đến trễ'**
  String get reviewReasonLate;

  /// No description provided for @reviewReasonNotAsPortfolio.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh không như mẫu'**
  String get reviewReasonNotAsPortfolio;

  /// No description provided for @reviewReasonSlowDelivery.
  ///
  /// In vi, this message translates to:
  /// **'Giao ảnh chậm'**
  String get reviewReasonSlowDelivery;

  /// No description provided for @reviewReasonAttitude.
  ///
  /// In vi, this message translates to:
  /// **'Thái độ'**
  String get reviewReasonAttitude;

  /// No description provided for @reviewReasonPriceChanged.
  ///
  /// In vi, this message translates to:
  /// **'Đổi giá'**
  String get reviewReasonPriceChanged;

  /// No description provided for @reviewReasonOther.
  ///
  /// In vi, this message translates to:
  /// **'Khác'**
  String get reviewReasonOther;

  /// No description provided for @reviewNeedVerdict.
  ///
  /// In vi, this message translates to:
  /// **'Chọn cà chua hoặc gạch'**
  String get reviewNeedVerdict;

  /// No description provided for @reviewNeedReason.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ít nhất một lý do'**
  String get reviewNeedReason;

  /// No description provided for @reviewTextTooShort.
  ///
  /// In vi, this message translates to:
  /// **'Viết ít nhất 10 ký tự'**
  String get reviewTextTooShort;

  /// No description provided for @reviewShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ ảnh bạn thích'**
  String get reviewShare;

  /// No description provided for @reviewOptional.
  ///
  /// In vi, this message translates to:
  /// **'Tuỳ chọn'**
  String get reviewOptional;

  /// No description provided for @reviewShareHint.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh hiện trong \'Buổi chụp thật\' trên Trang chủ và hồ sơ {name}, có tag nhiếp ảnh gia'**
  String reviewShareHint(String name);

  /// No description provided for @reviewOnly.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ đánh giá'**
  String get reviewOnly;

  /// No description provided for @reviewSubmitShare.
  ///
  /// In vi, this message translates to:
  /// **'Gửi & chia sẻ {count} ảnh'**
  String reviewSubmitShare(int count);

  /// No description provided for @reviewSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Gửi đánh giá'**
  String get reviewSubmit;

  /// No description provided for @reviewNotYet.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp chưa hoàn thành nên chưa đánh giá được.'**
  String get reviewNotYet;

  /// No description provided for @reviewThanks.
  ///
  /// In vi, this message translates to:
  /// **'Cảm ơn bạn đã đánh giá!'**
  String get reviewThanks;

  /// No description provided for @reviewUploadFailed.
  ///
  /// In vi, this message translates to:
  /// **'Tải ảnh lỗi. Thử lại'**
  String get reviewUploadFailed;

  /// No description provided for @reviewsMore.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm'**
  String get reviewsMore;

  /// No description provided for @reviewSharedLink.
  ///
  /// In vi, this message translates to:
  /// **'Xem ảnh đã chia sẻ'**
  String get reviewSharedLink;

  /// No description provided for @reviewAlreadyDone.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã đánh giá buổi chụp này.'**
  String get reviewAlreadyDone;

  /// No description provided for @reviewsAnonymousName.
  ///
  /// In vi, this message translates to:
  /// **'Khách hàng'**
  String get reviewsAnonymousName;

  /// No description provided for @reviewThumbLabel.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh buổi chụp'**
  String get reviewThumbLabel;

  /// No description provided for @reviewErrorForbidden.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không thể đánh giá buổi chụp này.'**
  String get reviewErrorForbidden;

  /// No description provided for @reviewPhotoUploading.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh {index} đang tải lên, {percent}%'**
  String reviewPhotoUploading(int index, int percent);

  /// No description provided for @setupTypeHeading.
  ///
  /// In vi, this message translates to:
  /// **'Bạn nhận việc với tư cách'**
  String get setupTypeHeading;

  /// No description provided for @setupTypeIndividual.
  ///
  /// In vi, this message translates to:
  /// **'Cá nhân'**
  String get setupTypeIndividual;

  /// No description provided for @setupTypeIndividualBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn tự chụp và nhận booking. Có giải thưởng? Thêm sau để lên hạng Nhiếp ảnh gia (NAG).'**
  String get setupTypeIndividualBody;

  /// No description provided for @setupTypeStudio.
  ///
  /// In vi, this message translates to:
  /// **'Studio'**
  String get setupTypeStudio;

  /// No description provided for @setupTypeStudioBody.
  ///
  /// In vi, this message translates to:
  /// **'Cơ sở kinh doanh chụp ảnh, có địa chỉ. Thêm thành viên: sắp có.'**
  String get setupTypeStudioBody;

  /// No description provided for @setupTypeNote.
  ///
  /// In vi, this message translates to:
  /// **'Đổi Cá nhân ↔ Studio được trong Cài đặt khi không còn booking đang chạy.'**
  String get setupTypeNote;

  /// No description provided for @setupStudioName.
  ///
  /// In vi, this message translates to:
  /// **'Tên studio'**
  String get setupStudioName;

  /// No description provided for @setupStudioAddress.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ cơ sở'**
  String get setupStudioAddress;

  /// No description provided for @setupStudioLine.
  ///
  /// In vi, this message translates to:
  /// **'Số nhà, đường'**
  String get setupStudioLine;

  /// No description provided for @setupStudioWard.
  ///
  /// In vi, this message translates to:
  /// **'Phường / xã'**
  String get setupStudioWard;

  /// No description provided for @setupStudioDistrict.
  ///
  /// In vi, this message translates to:
  /// **'Quận / huyện'**
  String get setupStudioDistrict;

  /// No description provided for @setupStudioCity.
  ///
  /// In vi, this message translates to:
  /// **'Tỉnh / thành phố'**
  String get setupStudioCity;

  /// No description provided for @setupStudioLineError.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số nhà, đường (ít nhất 5 ký tự).'**
  String get setupStudioLineError;

  /// No description provided for @setupStudioWardError.
  ///
  /// In vi, this message translates to:
  /// **'Phường / xã tối đa 60 ký tự.'**
  String get setupStudioWardError;

  /// No description provided for @setupStudioDistrictError.
  ///
  /// In vi, this message translates to:
  /// **'Nhập quận / huyện.'**
  String get setupStudioDistrictError;

  /// No description provided for @setupStudioCityError.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tỉnh / thành phố.'**
  String get setupStudioCityError;

  /// No description provided for @setupStudioAddressNote.
  ///
  /// In vi, this message translates to:
  /// **'Khách chỉ thấy tới quận; địa chỉ đầy đủ hiện sau khi đã đặt.'**
  String get setupStudioAddressNote;

  /// No description provided for @providerNotEligible.
  ///
  /// In vi, this message translates to:
  /// **'Còn booking chưa xong hoặc tiền đang giữ. Hoàn tất chúng trước khi đổi.'**
  String get providerNotEligible;

  /// No description provided for @settingsProviderType.
  ///
  /// In vi, this message translates to:
  /// **'Hình thức nhận việc'**
  String get settingsProviderType;

  /// No description provided for @settingsProviderArtist.
  ///
  /// In vi, this message translates to:
  /// **'Cá nhân · Nhiếp ảnh gia'**
  String get settingsProviderArtist;

  /// No description provided for @providerTypeSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get providerTypeSave;

  /// No description provided for @providerTypeKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ nguyên'**
  String get providerTypeKeep;

  /// No description provided for @providerLoseArtistBody.
  ///
  /// In vi, this message translates to:
  /// **'Đổi sang Studio sẽ bỏ hạng Nhiếp ảnh gia. Giải thưởng vẫn giữ.'**
  String get providerLoseArtistBody;

  /// No description provided for @providerLoseArtistConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Đổi sang Studio'**
  String get providerLoseArtistConfirm;

  /// No description provided for @createAlbumLabel.
  ///
  /// In vi, this message translates to:
  /// **'Album · tuỳ chọn'**
  String get createAlbumLabel;

  /// No description provided for @albumPickTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xếp vào album'**
  String get albumPickTitle;

  /// No description provided for @albumPickNone.
  ///
  /// In vi, this message translates to:
  /// **'Không xếp album'**
  String get albumPickNone;

  /// No description provided for @albumPickNoneSub.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ hiện ở Dòng thời gian'**
  String get albumPickNoneSub;

  /// No description provided for @albumPickCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} bài'**
  String albumPickCount(int n);

  /// No description provided for @albumPickRecent.
  ///
  /// In vi, this message translates to:
  /// **'dùng gần nhất'**
  String get albumPickRecent;

  /// No description provided for @albumPickNew.
  ///
  /// In vi, this message translates to:
  /// **'Album mới'**
  String get albumPickNew;

  /// No description provided for @albumPickCreate.
  ///
  /// In vi, this message translates to:
  /// **'Tạo'**
  String get albumPickCreate;

  /// No description provided for @albumPickDup.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã có album tên này'**
  String get albumPickDup;

  /// No description provided for @albumPickLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã có đủ 30 album.'**
  String get albumPickLimit;

  /// No description provided for @albumPickCreateError.
  ///
  /// In vi, this message translates to:
  /// **'Không tạo được album. Thử lại sau.'**
  String get albumPickCreateError;

  /// No description provided for @albumPickLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được danh sách album.'**
  String get albumPickLoadError;

  /// No description provided for @portfolioAlbumCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} album'**
  String portfolioAlbumCount(int n);

  /// No description provided for @portfolioArrange.
  ///
  /// In vi, this message translates to:
  /// **'Sắp xếp'**
  String get portfolioArrange;

  /// No description provided for @albumDetailCounts.
  ///
  /// In vi, this message translates to:
  /// **'{posts} bài · {photos} ảnh'**
  String albumDetailCounts(int posts, int photos);

  /// No description provided for @albumDetailEmptyOwner.
  ///
  /// In vi, this message translates to:
  /// **'Album chưa có bài'**
  String get albumDetailEmptyOwner;

  /// No description provided for @albumDetailEmptyOwnerBody.
  ///
  /// In vi, this message translates to:
  /// **'Thêm bài để album hiện trên hồ sơ của bạn.'**
  String get albumDetailEmptyOwnerBody;

  /// No description provided for @albumDetailAddPosts.
  ///
  /// In vi, this message translates to:
  /// **'Thêm bài'**
  String get albumDetailAddPosts;

  /// No description provided for @albumDetailGone.
  ///
  /// In vi, this message translates to:
  /// **'Album này không còn'**
  String get albumDetailGone;

  /// No description provided for @albumDetailGoneBody.
  ///
  /// In vi, this message translates to:
  /// **'Album có thể đã bị xoá hoặc chưa có bài nào.'**
  String get albumDetailGoneBody;

  /// No description provided for @albumDetailShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ album'**
  String get albumDetailShare;

  /// No description provided for @albumDetailLinkCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép liên kết album'**
  String get albumDetailLinkCopied;

  /// No description provided for @albumDetailMenu.
  ///
  /// In vi, this message translates to:
  /// **'Tuỳ chọn album'**
  String get albumDetailMenu;

  /// No description provided for @albumDetailArrange.
  ///
  /// In vi, this message translates to:
  /// **'Sắp xếp bài'**
  String get albumDetailArrange;

  /// No description provided for @albumDetailArrangeDone.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get albumDetailArrangeDone;

  /// No description provided for @albumDetailRemove.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ khỏi album'**
  String get albumDetailRemove;

  /// No description provided for @albumDetailRemoveFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa bỏ được bài khỏi album.'**
  String get albumDetailRemoveFailed;

  /// No description provided for @albumDetailDelete.
  ///
  /// In vi, this message translates to:
  /// **'Xoá album'**
  String get albumDetailDelete;

  /// No description provided for @albumDetailDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xoá album này?'**
  String get albumDetailDeleteTitle;

  /// No description provided for @albumDetailDeleteBody.
  ///
  /// In vi, this message translates to:
  /// **'Bài trong album không bị xoá, chuyển về Chưa xếp album.'**
  String get albumDetailDeleteBody;

  /// No description provided for @albumDetailDeleteError.
  ///
  /// In vi, this message translates to:
  /// **'Không xoá được album. Thử lại sau.'**
  String get albumDetailDeleteError;

  /// No description provided for @albumDetailReordered.
  ///
  /// In vi, this message translates to:
  /// **'Đã đổi thứ tự'**
  String get albumDetailReordered;

  /// No description provided for @albumDetailReorderFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu được thứ tự'**
  String get albumDetailReorderFailed;

  /// No description provided for @albumDetailUndo.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tác'**
  String get albumDetailUndo;

  /// No description provided for @albumDetailArrangeLoadFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải hết bài để sắp xếp. Thử lại sau.'**
  String get albumDetailArrangeLoadFailed;

  /// No description provided for @profileMyAlbums.
  ///
  /// In vi, this message translates to:
  /// **'Album của tôi'**
  String get profileMyAlbums;

  /// No description provided for @profileMyAlbumsSub.
  ///
  /// In vi, this message translates to:
  /// **'Gom bài thành album, sắp xếp thứ tự trên hồ sơ'**
  String get profileMyAlbumsSub;

  /// No description provided for @myAlbumsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Album của tôi'**
  String get myAlbumsTitle;

  /// No description provided for @myAlbumsHint.
  ///
  /// In vi, this message translates to:
  /// **'Thứ tự dưới đây là thứ tự trên hồ sơ. Giữ ≡ rồi kéo, hoặc chạm … → Chuyển lên / xuống.'**
  String get myAlbumsHint;

  /// No description provided for @myAlbumsFeatured.
  ///
  /// In vi, this message translates to:
  /// **'hiện rộng'**
  String get myAlbumsFeatured;

  /// No description provided for @myAlbumsUnsorted.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xếp album'**
  String get myAlbumsUnsorted;

  /// No description provided for @myAlbumsUnsortedSub.
  ///
  /// In vi, this message translates to:
  /// **'{n} bài · chỉ ở Dòng thời gian'**
  String myAlbumsUnsortedSub(String n);

  /// No description provided for @myAlbumsEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Gom bài thành album để khách xem theo bộ'**
  String get myAlbumsEmptyTitle;

  /// No description provided for @myAlbumsEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Bài chưa xếp album vẫn hiện ở Dòng thời gian.'**
  String get myAlbumsEmptyBody;

  /// No description provided for @myAlbumsOpen.
  ///
  /// In vi, this message translates to:
  /// **'Xem album'**
  String get myAlbumsOpen;

  /// No description provided for @myAlbumsEdit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa'**
  String get myAlbumsEdit;

  /// No description provided for @albumEditNew.
  ///
  /// In vi, this message translates to:
  /// **'Album mới'**
  String get albumEditNew;

  /// No description provided for @albumEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sửa album'**
  String get albumEditTitle;

  /// No description provided for @albumEditClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get albumEditClose;

  /// No description provided for @albumEditName.
  ///
  /// In vi, this message translates to:
  /// **'Tên album · bắt buộc'**
  String get albumEditName;

  /// No description provided for @albumEditNameCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} / {max}'**
  String albumEditNameCount(int n, int max);

  /// No description provided for @albumEditNameRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên album'**
  String get albumEditNameRequired;

  /// No description provided for @albumEditDesc.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả · tuỳ chọn'**
  String get albumEditDesc;

  /// No description provided for @albumEditCover.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh bìa'**
  String get albumEditCover;

  /// No description provided for @albumEditCoverAuto.
  ///
  /// In vi, this message translates to:
  /// **'Tự động: ảnh đầu tiên của album'**
  String get albumEditCoverAuto;

  /// No description provided for @albumEditCoverChosen.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn một ảnh làm bìa'**
  String get albumEditCoverChosen;

  /// No description provided for @albumEditCoverPick.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ảnh'**
  String get albumEditCoverPick;

  /// No description provided for @albumEditCoverTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ảnh bìa'**
  String get albumEditCoverTitle;

  /// No description provided for @albumEditCoverReset.
  ///
  /// In vi, this message translates to:
  /// **'Dùng ảnh tự động'**
  String get albumEditCoverReset;

  /// No description provided for @albumEditCoverLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được ảnh của album.'**
  String get albumEditCoverLoadError;

  /// No description provided for @albumEditCoverTile.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh {index} trên {count}'**
  String albumEditCoverTile(int index, int count);

  /// No description provided for @albumEditNote.
  ///
  /// In vi, this message translates to:
  /// **'Album trống chưa hiện trên hồ sơ. Thêm bài ngay sau khi tạo.'**
  String get albumEditNote;

  /// No description provided for @albumEditCreate.
  ///
  /// In vi, this message translates to:
  /// **'Tạo và thêm bài'**
  String get albumEditCreate;

  /// No description provided for @albumEditSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get albumEditSave;

  /// No description provided for @albumEditSaveError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu được album. Thử lại sau.'**
  String get albumEditSaveError;

  /// No description provided for @albumEditDiscardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thay đổi?'**
  String get albumEditDiscardTitle;

  /// No description provided for @albumEditDiscardBody.
  ///
  /// In vi, this message translates to:
  /// **'Những gì bạn vừa nhập sẽ mất.'**
  String get albumEditDiscardBody;

  /// No description provided for @albumEditDiscard.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ'**
  String get albumEditDiscard;

  /// No description provided for @albumEditKeep.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục sửa'**
  String get albumEditKeep;

  /// No description provided for @addPostsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thêm bài vào album'**
  String get addPostsTitle;

  /// No description provided for @addPostsSelected.
  ///
  /// In vi, this message translates to:
  /// **'{n} đã chọn'**
  String addPostsSelected(int n);

  /// No description provided for @addPostsTabUnsorted.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xếp · {n}'**
  String addPostsTabUnsorted(String n);

  /// No description provided for @addPostsTabAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả bài · {n}'**
  String addPostsTabAll(String n);

  /// No description provided for @addPostsMoveWarn.
  ///
  /// In vi, this message translates to:
  /// **'{n} bài đang ở \"{album}\" sẽ chuyển sang album này.'**
  String addPostsMoveWarn(int n, String album);

  /// No description provided for @addPostsMoveWarnMany.
  ///
  /// In vi, this message translates to:
  /// **'{n} bài đang ở album khác sẽ chuyển sang album này.'**
  String addPostsMoveWarnMany(int n);

  /// No description provided for @addPostsAdd.
  ///
  /// In vi, this message translates to:
  /// **'Thêm {n} bài'**
  String addPostsAdd(int n);

  /// No description provided for @addPostsPick.
  ///
  /// In vi, this message translates to:
  /// **'Chọn bài để thêm'**
  String get addPostsPick;

  /// No description provided for @addPostsFull.
  ///
  /// In vi, this message translates to:
  /// **'Album đã đủ 200 bài'**
  String get addPostsFull;

  /// No description provided for @addPostsNoneTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng bài trước'**
  String get addPostsNoneTitle;

  /// No description provided for @addPostsNoneBody.
  ///
  /// In vi, this message translates to:
  /// **'Bài bạn đăng sẽ hiện ở đây để xếp vào album.'**
  String get addPostsNoneBody;

  /// No description provided for @addPostsNoneAction.
  ///
  /// In vi, this message translates to:
  /// **'Đăng bài'**
  String get addPostsNoneAction;

  /// No description provided for @addPostsUnsortedEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Mọi bài của bạn đã nằm trong album.'**
  String get addPostsUnsortedEmpty;

  /// No description provided for @addPostsLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được bài. Thử lại sau.'**
  String get addPostsLoadError;

  /// No description provided for @addPostsError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thêm được bài. Thử lại sau.'**
  String get addPostsError;

  /// No description provided for @addPostsPartial.
  ///
  /// In vi, this message translates to:
  /// **'Đã thêm {done} bài, còn {left} bài chưa thêm được.'**
  String addPostsPartial(int done, int left);

  /// No description provided for @addPostsMore.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm bài'**
  String get addPostsMore;

  /// No description provided for @myAlbumsUnsortedSubUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Bài chưa xếp · chỉ ở Dòng thời gian'**
  String get myAlbumsUnsortedSubUnknown;

  /// No description provided for @s2501Title.
  ///
  /// In vi, this message translates to:
  /// **'Giải thưởng'**
  String get s2501Title;

  /// No description provided for @s2501Info.
  ///
  /// In vi, this message translates to:
  /// **'Về hạng Nhiếp ảnh gia'**
  String get s2501Info;

  /// No description provided for @s2501InfoBody.
  ///
  /// In vi, this message translates to:
  /// **'Khi có ít nhất 3 giải đã được duyệt, hồ sơ Cá nhân của bạn tự lên hạng Nhiếp ảnh gia và có tích vàng. Hồ sơ Studio vẫn khai giải được nhưng không tính hạng. Nếu số giải đã duyệt xuống dưới 3, hạng quay về Cá nhân. Chỉ giải đã duyệt hiện trên hồ sơ công khai.'**
  String get s2501InfoBody;

  /// No description provided for @s2501InfoClose.
  ///
  /// In vi, this message translates to:
  /// **'Đã hiểu'**
  String get s2501InfoClose;

  /// No description provided for @s2501Tier.
  ///
  /// In vi, this message translates to:
  /// **'Hạng Nhiếp ảnh gia (NAG)'**
  String get s2501Tier;

  /// No description provided for @s2501Remaining.
  ///
  /// In vi, this message translates to:
  /// **'Còn {n} giải đã duyệt nữa để nhận tích vàng'**
  String s2501Remaining(int n);

  /// No description provided for @s2501IsArtist.
  ///
  /// In vi, this message translates to:
  /// **'Bạn là Nhiếp ảnh gia · từ {date}'**
  String s2501IsArtist(String date);

  /// No description provided for @s2501EligiblePending.
  ///
  /// In vi, this message translates to:
  /// **'Đủ 3 giải và đã xác minh · hạng Nhiếp ảnh gia sẽ được cập nhật trong vòng 1 ngày'**
  String get s2501EligiblePending;

  /// No description provided for @s2501EligibleVerify.
  ///
  /// In vi, this message translates to:
  /// **'Đủ 3 giải · xác minh danh tính để lên Nhiếp ảnh gia'**
  String get s2501EligibleVerify;

  /// No description provided for @s2501VerifyNow.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh ngay'**
  String get s2501VerifyNow;

  /// No description provided for @s2501IsArtistNoDate.
  ///
  /// In vi, this message translates to:
  /// **'Bạn là Nhiếp ảnh gia'**
  String get s2501IsArtistNoDate;

  /// No description provided for @s2501Progress.
  ///
  /// In vi, this message translates to:
  /// **'{a} / {n} giải đã duyệt'**
  String s2501Progress(int a, int n);

  /// No description provided for @s2501ListedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đã khai'**
  String get s2501ListedTitle;

  /// No description provided for @s2501ListedCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} giải'**
  String s2501ListedCount(int n);

  /// No description provided for @s2501Add.
  ///
  /// In vi, this message translates to:
  /// **'Thêm giải thưởng'**
  String get s2501Add;

  /// No description provided for @s2501EmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Giải thưởng giúp khách tin tác phẩm của bạn'**
  String get s2501EmptyTitle;

  /// No description provided for @s2501EmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Khai giải kèm minh chứng. Giải được duyệt sẽ hiện trên hồ sơ của bạn.'**
  String get s2501EmptyBody;

  /// No description provided for @s2501LoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được giải thưởng. Thử lại sau.'**
  String get s2501LoadError;

  /// No description provided for @s2501RowTitle.
  ///
  /// In vi, this message translates to:
  /// **'{result} · {competition} {year}'**
  String s2501RowTitle(String result, String competition, int year);

  /// No description provided for @s2501Sent.
  ///
  /// In vi, this message translates to:
  /// **'gửi {date}'**
  String s2501Sent(String date);

  /// No description provided for @s2501DeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xoá giải thưởng?'**
  String get s2501DeleteTitle;

  /// No description provided for @s2501DeleteBody.
  ///
  /// In vi, this message translates to:
  /// **'Giải và minh chứng đã tải lên sẽ bị xoá.'**
  String get s2501DeleteBody;

  /// No description provided for @s2501Delete.
  ///
  /// In vi, this message translates to:
  /// **'Xoá'**
  String get s2501Delete;

  /// No description provided for @s2501DeleteError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xoá được giải. Thử lại sau.'**
  String get s2501DeleteError;

  /// No description provided for @s2501EditApprovedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sửa giải đã duyệt?'**
  String get s2501EditApprovedTitle;

  /// No description provided for @s2501EditApprovedBody.
  ///
  /// In vi, this message translates to:
  /// **'Giải sẽ được duyệt lại. Trong lúc chờ, giải ẩn khỏi hồ sơ công khai và không tính vào hạng.'**
  String get s2501EditApprovedBody;

  /// No description provided for @s2501EditApprovedGo.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục sửa'**
  String get s2501EditApprovedGo;

  /// No description provided for @s2502Add.
  ///
  /// In vi, this message translates to:
  /// **'Thêm giải thưởng'**
  String get s2502Add;

  /// No description provided for @s2502Edit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa giải thưởng'**
  String get s2502Edit;

  /// No description provided for @s2502Competition.
  ///
  /// In vi, this message translates to:
  /// **'Cuộc thi / triển lãm · bắt buộc'**
  String get s2502Competition;

  /// No description provided for @s2502CompetitionRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên cuộc thi hoặc triển lãm'**
  String get s2502CompetitionRequired;

  /// No description provided for @s2502Year.
  ///
  /// In vi, this message translates to:
  /// **'Năm'**
  String get s2502Year;

  /// No description provided for @s2502YearInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Năm từ 1950 đến {max}'**
  String s2502YearInvalid(int max);

  /// No description provided for @s2502Category.
  ///
  /// In vi, this message translates to:
  /// **'Hạng mục'**
  String get s2502Category;

  /// No description provided for @s2502Result.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả · bắt buộc'**
  String get s2502Result;

  /// No description provided for @s2502Work.
  ///
  /// In vi, this message translates to:
  /// **'Tác phẩm · tuỳ chọn'**
  String get s2502Work;

  /// No description provided for @s2502WorkNone.
  ///
  /// In vi, this message translates to:
  /// **'Không gắn tác phẩm'**
  String get s2502WorkNone;

  /// No description provided for @s2502WorkChosen.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn một tác phẩm'**
  String get s2502WorkChosen;

  /// No description provided for @s2502WorkTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tác phẩm'**
  String get s2502WorkTitle;

  /// No description provided for @s2502WorkClear.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ chọn tác phẩm'**
  String get s2502WorkClear;

  /// No description provided for @s2502WorkEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa có bài nào để gắn.'**
  String get s2502WorkEmpty;

  /// No description provided for @s2502WorkLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được bài của bạn. Thử lại sau.'**
  String get s2502WorkLoadError;

  /// No description provided for @s2502Proof.
  ///
  /// In vi, this message translates to:
  /// **'Minh chứng · bắt buộc'**
  String get s2502Proof;

  /// No description provided for @s2502ProofNone.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh giấy chứng nhận hoặc link trang công bố'**
  String get s2502ProofNone;

  /// No description provided for @s2502ProofSummary.
  ///
  /// In vi, this message translates to:
  /// **'{images} ảnh · {links} link'**
  String s2502ProofSummary(int images, int links);

  /// No description provided for @s2502ProofTitle.
  ///
  /// In vi, this message translates to:
  /// **'Minh chứng'**
  String get s2502ProofTitle;

  /// No description provided for @s2502ProofImages.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh giấy chứng nhận · {n} / {max}'**
  String s2502ProofImages(int n, int max);

  /// No description provided for @s2502ProofAddImage.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh'**
  String get s2502ProofAddImage;

  /// No description provided for @s2502ProofLinks.
  ///
  /// In vi, this message translates to:
  /// **'Link trang công bố · tối đa {max}'**
  String s2502ProofLinks(int max);

  /// No description provided for @s2502ProofAddLink.
  ///
  /// In vi, this message translates to:
  /// **'Thêm link'**
  String get s2502ProofAddLink;

  /// No description provided for @s2502LinkLabel.
  ///
  /// In vi, this message translates to:
  /// **'Link'**
  String get s2502LinkLabel;

  /// No description provided for @s2502LinkHttps.
  ///
  /// In vi, this message translates to:
  /// **'Link phải bắt đầu bằng https://'**
  String get s2502LinkHttps;

  /// No description provided for @s2502LinkRemove.
  ///
  /// In vi, this message translates to:
  /// **'Xoá link'**
  String get s2502LinkRemove;

  /// No description provided for @s2502ProofDone.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get s2502ProofDone;

  /// No description provided for @s2502TileUploading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải ảnh {n}'**
  String s2502TileUploading(int n);

  /// No description provided for @s2502TileFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được ảnh {n}. Chạm để thử lại'**
  String s2502TileFailed(int n);

  /// No description provided for @s2502TileDone.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh {n} đã tải'**
  String s2502TileDone(int n);

  /// No description provided for @s2502TileSaved.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh {n} đã gửi trước đó'**
  String s2502TileSaved(int n);

  /// No description provided for @s2502TileRemove.
  ///
  /// In vi, this message translates to:
  /// **'Xoá ảnh {n}'**
  String s2502TileRemove(int n);

  /// No description provided for @s2502Privacy.
  ///
  /// In vi, this message translates to:
  /// **'Minh chứng chỉ đội duyệt xem và được xoá 30 ngày sau khi duyệt xong. Duyệt trong 3 ngày làm việc.'**
  String get s2502Privacy;

  /// No description provided for @s2502Submit.
  ///
  /// In vi, this message translates to:
  /// **'Gửi duyệt'**
  String get s2502Submit;

  /// No description provided for @s2502SubmitWait.
  ///
  /// In vi, this message translates to:
  /// **'Đợi ảnh tải xong hoặc xoá ảnh lỗi trước khi gửi.'**
  String get s2502SubmitWait;

  /// No description provided for @s2502LoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được giải này. Thử lại sau.'**
  String get s2502LoadError;

  /// No description provided for @s2502SubmitError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được. Thử lại sau.'**
  String get s2502SubmitError;

  /// No description provided for @s2502SubmitLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã khai tối đa 50 giải.'**
  String get s2502SubmitLimit;

  /// No description provided for @s2502SubmitRejected.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin chưa hợp lệ. Kiểm tra lại các ô.'**
  String get s2502SubmitRejected;

  /// No description provided for @settingsAwards.
  ///
  /// In vi, this message translates to:
  /// **'Giải thưởng'**
  String get settingsAwards;

  /// No description provided for @settingsAwardsBody.
  ///
  /// In vi, this message translates to:
  /// **'Khai giải để lên hạng Nhiếp ảnh gia'**
  String get settingsAwardsBody;

  /// No description provided for @profileAwardNudge.
  ///
  /// In vi, this message translates to:
  /// **'Có giải thưởng? Lên hạng Nhiếp ảnh gia'**
  String get profileAwardNudge;

  /// No description provided for @profileAwardNudgeLater.
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get profileAwardNudgeLater;

  /// No description provided for @profileStatAwards.
  ///
  /// In vi, this message translates to:
  /// **'giải thưởng'**
  String get profileStatAwards;

  /// No description provided for @profileAwardSub.
  ///
  /// In vi, this message translates to:
  /// **'{competition} {year}'**
  String profileAwardSub(String competition, int year);

  /// No description provided for @profileAwardSubCategory.
  ///
  /// In vi, this message translates to:
  /// **'{competition} {year} · {category}'**
  String profileAwardSubCategory(String competition, int year, String category);

  /// No description provided for @profileAwardsMore.
  ///
  /// In vi, this message translates to:
  /// **'Xem cả {n} giải'**
  String profileAwardsMore(int n);

  /// No description provided for @notifSettingsTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt thông báo'**
  String get notifSettingsTooltip;

  /// No description provided for @notifTabAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get notifTabAll;

  /// No description provided for @notifTabBooking.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch'**
  String get notifTabBooking;

  /// No description provided for @notifTabWork.
  ///
  /// In vi, this message translates to:
  /// **'Công việc'**
  String get notifTabWork;

  /// No description provided for @notifTabEvents.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện'**
  String get notifTabEvents;

  /// No description provided for @notifTabSystem.
  ///
  /// In vi, this message translates to:
  /// **'Hệ thống'**
  String get notifTabSystem;

  /// No description provided for @notifUnreadHeader.
  ///
  /// In vi, this message translates to:
  /// **'{n} chưa đọc'**
  String notifUnreadHeader(int n);

  /// No description provided for @notifMarkAllRead.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu tất cả đã đọc'**
  String get notifMarkAllRead;

  /// No description provided for @notifSectionToday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay'**
  String get notifSectionToday;

  /// No description provided for @notifSectionWeek.
  ///
  /// In vi, this message translates to:
  /// **'7 ngày qua'**
  String get notifSectionWeek;

  /// No description provided for @notifSectionEarlier.
  ///
  /// In vi, this message translates to:
  /// **'Trước đó'**
  String get notifSectionEarlier;

  /// No description provided for @notifEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thông báo nào'**
  String get notifEmptyTitle;

  /// No description provided for @notifEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Lịch hẹn, tin nhắn và huy hiệu của bạn sẽ hiện ở đây.'**
  String get notifEmptyBody;

  /// No description provided for @notifEmptyCtaCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá nhiếp ảnh gia'**
  String get notifEmptyCtaCustomer;

  /// No description provided for @notifEmptyCtaPhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Mở Công việc'**
  String get notifEmptyCtaPhotographer;

  /// No description provided for @notifEmptyFiltered.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thông báo nào trong mục {tab}'**
  String notifEmptyFiltered(String tab);

  /// No description provided for @notifEmptyFilteredBody.
  ///
  /// In vi, this message translates to:
  /// **'Chọn mục khác để xem thêm.'**
  String get notifEmptyFilteredBody;

  /// No description provided for @notifTargetGone.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung này không còn'**
  String get notifTargetGone;

  /// No description provided for @notifMuted.
  ///
  /// In vi, this message translates to:
  /// **'Đã tắt loại thông báo này'**
  String get notifMuted;

  /// No description provided for @notifUndo.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tác'**
  String get notifUndo;

  /// No description provided for @notifTimeNow.
  ///
  /// In vi, this message translates to:
  /// **'Vừa xong'**
  String get notifTimeNow;

  /// No description provided for @notifTimeMinutes.
  ///
  /// In vi, this message translates to:
  /// **'{n} phút'**
  String notifTimeMinutes(int n);

  /// No description provided for @notifTimeHours.
  ///
  /// In vi, this message translates to:
  /// **'{n} giờ'**
  String notifTimeHours(int n);

  /// No description provided for @notifTimeYesterday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm qua'**
  String get notifTimeYesterday;

  /// No description provided for @notifTimeDays.
  ///
  /// In vi, this message translates to:
  /// **'{n} ngày'**
  String notifTimeDays(int n);

  /// No description provided for @notifRowSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo, {n} thông báo chưa đọc, {title}'**
  String notifRowSemantics(int n, String title);

  /// No description provided for @notifRowSemanticsRead.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo, {title}'**
  String notifRowSemanticsRead(String title);

  /// No description provided for @notifLoadMoreError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải thêm được. Kéo xuống để thử lại.'**
  String get notifLoadMoreError;

  /// be#63 S17: the spot of a saved-spot notice, and how many more spots it covers (booking-be notification_render.ts spotNames).
  ///
  /// In vi, this message translates to:
  /// **'{more, plural, =0{{name}} other{{name} và {more} điểm khác}}'**
  String notifSpotNames(String name, int more);

  /// be#63 S17 spot_in_season title; spotNames is notifSpotNames.
  ///
  /// In vi, this message translates to:
  /// **'{spotNames} vào mùa chụp đẹp'**
  String notifSpotInSeasonTitle(String spotNames);

  /// be#63 S17 spot_in_season body.
  ///
  /// In vi, this message translates to:
  /// **'Điểm bạn đã lưu hoặc theo dõi vừa vào mùa. Xem điểm để lên kế hoạch.'**
  String get notifSpotInSeasonBody;

  /// be#63 S17 spot_weekend_providers title; spotNames is notifSpotNames.
  ///
  /// In vi, this message translates to:
  /// **'{providers} thợ nhận chụp tại {spotNames} cuối tuần này'**
  String notifSpotWeekendTitle(int providers, String spotNames);

  /// be#63 S17 spot_weekend_providers body.
  ///
  /// In vi, this message translates to:
  /// **'Xem lịch rảnh và đặt sớm để giữ chỗ.'**
  String get notifSpotWeekendBody;

  /// No description provided for @settingsNotificationsBody.
  ///
  /// In vi, this message translates to:
  /// **'Push, giờ yên lặng, nhắc buổi chụp'**
  String get settingsNotificationsBody;

  /// No description provided for @notifSettingsOsOffTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo đang tắt trên máy'**
  String get notifSettingsOsOffTitle;

  /// No description provided for @notifSettingsOsOffBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn sẽ không nhận push cho tới khi bật lại.'**
  String get notifSettingsOsOffBody;

  /// No description provided for @notifSettingsOpenSettings.
  ///
  /// In vi, this message translates to:
  /// **'Mở Cài đặt'**
  String get notifSettingsOpenSettings;

  /// No description provided for @notifSettingsColType.
  ///
  /// In vi, this message translates to:
  /// **'Loại'**
  String get notifSettingsColType;

  /// No description provided for @notifSettingsColPush.
  ///
  /// In vi, this message translates to:
  /// **'Push'**
  String get notifSettingsColPush;

  /// No description provided for @notifSettingsColInApp.
  ///
  /// In vi, this message translates to:
  /// **'Trong app'**
  String get notifSettingsColInApp;

  /// No description provided for @notifSettingsPushOffOs.
  ///
  /// In vi, this message translates to:
  /// **'Đang tắt trên máy'**
  String get notifSettingsPushOffOs;

  /// No description provided for @notifSettingsCatBooking.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch và thanh toán'**
  String get notifSettingsCatBooking;

  /// No description provided for @notifSettingsCatJobs.
  ///
  /// In vi, this message translates to:
  /// **'Việc đăng tuyển'**
  String get notifSettingsCatJobs;

  /// No description provided for @notifSettingsCatInstant.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ngay'**
  String get notifSettingsCatInstant;

  /// No description provided for @notifSettingsCatEvents.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện'**
  String get notifSettingsCatEvents;

  /// No description provided for @notifSettingsCatChat.
  ///
  /// In vi, this message translates to:
  /// **'Tin nhắn'**
  String get notifSettingsCatChat;

  /// No description provided for @notifSettingsCatBadges.
  ///
  /// In vi, this message translates to:
  /// **'Huy hiệu và đánh giá'**
  String get notifSettingsCatBadges;

  /// No description provided for @notifSettingsCatPromo.
  ///
  /// In vi, this message translates to:
  /// **'Khuyến mãi'**
  String get notifSettingsCatPromo;

  /// No description provided for @notifSwitchOn.
  ///
  /// In vi, this message translates to:
  /// **'{group}, {channel}, bật'**
  String notifSwitchOn(String group, String channel);

  /// No description provided for @notifSwitchOff.
  ///
  /// In vi, this message translates to:
  /// **'{group}, {channel}, tắt'**
  String notifSwitchOff(String group, String channel);

  /// No description provided for @notifSwitchLocked.
  ///
  /// In vi, this message translates to:
  /// **'{group}, {channel}, luôn bật'**
  String notifSwitchLocked(String group, String channel);

  /// No description provided for @notifSettingsQuietTitle.
  ///
  /// In vi, this message translates to:
  /// **'Giờ yên lặng'**
  String get notifSettingsQuietTitle;

  /// No description provided for @notifSettingsQuietLine.
  ///
  /// In vi, this message translates to:
  /// **'{from}–{to} · chỉ thông báo quan trọng vẫn có âm'**
  String notifSettingsQuietLine(String from, String to);

  /// No description provided for @notifSettingsQuietSwitchOn.
  ///
  /// In vi, this message translates to:
  /// **'Giờ yên lặng, bật'**
  String get notifSettingsQuietSwitchOn;

  /// No description provided for @notifSettingsQuietSwitchOff.
  ///
  /// In vi, this message translates to:
  /// **'Giờ yên lặng, tắt'**
  String get notifSettingsQuietSwitchOff;

  /// No description provided for @notifSettingsPickFrom.
  ///
  /// In vi, this message translates to:
  /// **'Yên lặng từ'**
  String get notifSettingsPickFrom;

  /// No description provided for @notifSettingsPickTo.
  ///
  /// In vi, this message translates to:
  /// **'Yên lặng đến'**
  String get notifSettingsPickTo;

  /// No description provided for @notifSettingsRemindersTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhắc buổi chụp'**
  String get notifSettingsRemindersTitle;

  /// No description provided for @notifSettingsReminder24.
  ///
  /// In vi, this message translates to:
  /// **'24 giờ'**
  String get notifSettingsReminder24;

  /// No description provided for @notifSettingsReminder2.
  ///
  /// In vi, this message translates to:
  /// **'2 giờ'**
  String get notifSettingsReminder2;

  /// No description provided for @notifSettingsSaveError.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được, thử lại'**
  String get notifSettingsSaveError;

  /// No description provided for @primerTitleCustomerBooking.
  ///
  /// In vi, this message translates to:
  /// **'Bật thông báo để biết khi {name} nhận lịch'**
  String primerTitleCustomerBooking(String name);

  /// No description provided for @primerTitleCustomerTicket.
  ///
  /// In vi, this message translates to:
  /// **'Bật thông báo để được nhắc trước khi {event} bắt đầu'**
  String primerTitleCustomerTicket(String event);

  /// No description provided for @primerTicketBenefit1.
  ///
  /// In vi, this message translates to:
  /// **'Nhắc trước khi sự kiện bắt đầu, kèm giờ và điểm tập trung'**
  String get primerTicketBenefit1;

  /// No description provided for @primerTitleCustomerInstant.
  ///
  /// In vi, this message translates to:
  /// **'Bật thông báo để biết khi có người nhận chụp ngay'**
  String get primerTitleCustomerInstant;

  /// No description provided for @primerTitlePhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Bật thông báo để không bỏ lỡ lời mời việc'**
  String get primerTitlePhotographer;

  /// No description provided for @primerBenefit1.
  ///
  /// In vi, this message translates to:
  /// **'Biết ngay khi lịch được nhận hoặc thay đổi'**
  String get primerBenefit1;

  /// No description provided for @primerBenefit2.
  ///
  /// In vi, this message translates to:
  /// **'Nhắc trước giờ chụp, không lỡ hẹn'**
  String get primerBenefit2;

  /// No description provided for @primerBenefit3.
  ///
  /// In vi, this message translates to:
  /// **'Tin nhắn mới khi app đang ở nền'**
  String get primerBenefit3;

  /// No description provided for @primerNote.
  ///
  /// In vi, this message translates to:
  /// **'Chọn \"Để sau\", chúng tôi sẽ hỏi lại sau 7 ngày.'**
  String get primerNote;

  /// No description provided for @primerEnabled.
  ///
  /// In vi, this message translates to:
  /// **'Đã bật thông báo'**
  String get primerEnabled;

  /// No description provided for @badgesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Huy hiệu'**
  String get badgesTitle;

  /// No description provided for @badgesFromReviews.
  ///
  /// In vi, this message translates to:
  /// **'Từ đánh giá'**
  String get badgesFromReviews;

  /// No description provided for @badgesFromSystem.
  ///
  /// In vi, this message translates to:
  /// **'Từ hệ thống'**
  String get badgesFromSystem;

  /// No description provided for @badgesFraction.
  ///
  /// In vi, this message translates to:
  /// **'{a} / {b}'**
  String badgesFraction(int a, int b);

  /// No description provided for @badgesSectionSemantics.
  ///
  /// In vi, this message translates to:
  /// **'{title}, đạt {a} trên {b}'**
  String badgesSectionSemantics(String title, int a, int b);

  /// No description provided for @badgesEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có huy hiệu nào'**
  String get badgesEmptyTitle;

  /// No description provided for @badgesEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Huy hiệu sẽ hiện ở đây khi người này đạt được.'**
  String get badgesEmptyBody;

  /// No description provided for @badgesLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được huy hiệu'**
  String get badgesLoadError;

  /// No description provided for @badgesNearest.
  ///
  /// In vi, this message translates to:
  /// **'Gần đạt nhất: {name} · {cur} / {target}'**
  String badgesNearest(String name, int cur, int target);

  /// No description provided for @badgesAwardedOn.
  ///
  /// In vi, this message translates to:
  /// **'Đạt ngày {date}'**
  String badgesAwardedOn(String date);

  /// No description provided for @badgesSheetProgress.
  ///
  /// In vi, this message translates to:
  /// **'{cur} / {target}'**
  String badgesSheetProgress(int cur, int target);

  /// No description provided for @earningsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thu nhập'**
  String get earningsTitle;

  /// No description provided for @earningsNotice.
  ///
  /// In vi, this message translates to:
  /// **'Chi tự động mỗi ngày · lần chi đầu do staff duyệt · phí chuyển do nền tảng trả'**
  String get earningsNotice;

  /// No description provided for @earningsHeld.
  ///
  /// In vi, this message translates to:
  /// **'Đang giữ'**
  String get earningsHeld;

  /// No description provided for @earningsSoon.
  ///
  /// In vi, this message translates to:
  /// **'Chờ chi trả'**
  String get earningsSoon;

  /// No description provided for @earningsReceived.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận'**
  String get earningsReceived;

  /// No description provided for @earningsStateHeld.
  ///
  /// In vi, this message translates to:
  /// **'Đang giữ'**
  String get earningsStateHeld;

  /// No description provided for @earningsStateReleased.
  ///
  /// In vi, this message translates to:
  /// **'Chờ chi trả'**
  String get earningsStateReleased;

  /// No description provided for @earningsStatePaid.
  ///
  /// In vi, this message translates to:
  /// **'Đã chuyển'**
  String get earningsStatePaid;

  /// No description provided for @earningsStateDispute.
  ///
  /// In vi, this message translates to:
  /// **'Đang khiếu nại'**
  String get earningsStateDispute;

  /// No description provided for @earningsAddAccount.
  ///
  /// In vi, this message translates to:
  /// **'Thêm tài khoản để nhận tiền'**
  String get earningsAddAccount;

  /// No description provided for @earningsAddAccountSub.
  ///
  /// In vi, this message translates to:
  /// **'Cần có trước khi chuyển khoản'**
  String get earningsAddAccountSub;

  /// No description provided for @earningsItems.
  ///
  /// In vi, this message translates to:
  /// **'Các khoản'**
  String get earningsItems;

  /// No description provided for @earningsMonth.
  ///
  /// In vi, this message translates to:
  /// **'Tháng {month}'**
  String earningsMonth(int month);

  /// No description provided for @earningsMonthYear.
  ///
  /// In vi, this message translates to:
  /// **'Tháng {month}/{year}'**
  String earningsMonthYear(int month, int year);

  /// No description provided for @earningsPayoutFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển khoản lỗi, kiểm tra tài khoản'**
  String get earningsPayoutFailed;

  /// No description provided for @earningsHoldReason.
  ///
  /// In vi, this message translates to:
  /// **'Lý do: {reason}'**
  String earningsHoldReason(String reason);

  /// No description provided for @earningsHoldDispute.
  ///
  /// In vi, this message translates to:
  /// **'Khách đã báo vấn đề, đang chờ xử lý'**
  String get earningsHoldDispute;

  /// No description provided for @earningsHoldPayoutOnHold.
  ///
  /// In vi, this message translates to:
  /// **'Lô chi trả đang tạm giữ'**
  String get earningsHoldPayoutOnHold;

  /// No description provided for @earningsCustomerFallback.
  ///
  /// In vi, this message translates to:
  /// **'Khách'**
  String get earningsCustomerFallback;

  /// No description provided for @earningsEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có khoản thu nào'**
  String get earningsEmptyTitle;

  /// No description provided for @earningsEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Khoản đầu tiên hiện ở đây khi khách đặt lịch và thanh toán.'**
  String get earningsEmptyBody;

  /// No description provided for @earningsMore.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm'**
  String get earningsMore;

  /// No description provided for @earningsLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được thu nhập'**
  String get earningsLoadError;

  /// No description provided for @earningsBreakdownReleased.
  ///
  /// In vi, this message translates to:
  /// **'Đã chuyển theo mốc'**
  String get earningsBreakdownReleased;

  /// No description provided for @earningsBreakdownPaidOn.
  ///
  /// In vi, this message translates to:
  /// **'Ngày chuyển'**
  String get earningsBreakdownPaidOn;

  /// No description provided for @earningsBreakdownAmount.
  ///
  /// In vi, this message translates to:
  /// **'Số tiền'**
  String get earningsBreakdownAmount;

  /// No description provided for @earningsBreakdownFee.
  ///
  /// In vi, this message translates to:
  /// **'Hoa hồng ({percent})'**
  String earningsBreakdownFee(String percent);

  /// No description provided for @earningsBreakdownTax.
  ///
  /// In vi, this message translates to:
  /// **'Thuế khấu trừ ({percent})'**
  String earningsBreakdownTax(String percent);

  /// No description provided for @earningsBreakdownNet.
  ///
  /// In vi, this message translates to:
  /// **'Thực nhận'**
  String get earningsBreakdownNet;

  /// No description provided for @earningsBreakdownNetEstimated.
  ///
  /// In vi, this message translates to:
  /// **'Thực nhận dự kiến'**
  String get earningsBreakdownNetEstimated;

  /// No description provided for @earningsMilestones.
  ///
  /// In vi, this message translates to:
  /// **'mốc {done}/{total}'**
  String earningsMilestones(int done, int total);

  /// No description provided for @earningsMilestonesAll.
  ///
  /// In vi, this message translates to:
  /// **'đủ {total} mốc'**
  String earningsMilestonesAll(int total);

  /// No description provided for @payoutAccountTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản nhận tiền'**
  String get payoutAccountTitle;

  /// No description provided for @profileEarnings.
  ///
  /// In vi, this message translates to:
  /// **'Thu nhập'**
  String get profileEarnings;

  /// No description provided for @profileEarningsSub.
  ///
  /// In vi, this message translates to:
  /// **'Tiền đang giữ, sắp nhận và đã nhận'**
  String get profileEarningsSub;

  /// No description provided for @payoutAccountIntro.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tài khoản đứng tên bạn, tiền sẽ chi tự động vào đây.'**
  String get payoutAccountIntro;

  /// No description provided for @payoutAccountBank.
  ///
  /// In vi, this message translates to:
  /// **'Ngân hàng'**
  String get payoutAccountBank;

  /// No description provided for @payoutAccountBankPick.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngân hàng'**
  String get payoutAccountBankPick;

  /// No description provided for @payoutAccountBankSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm ngân hàng'**
  String get payoutAccountBankSearch;

  /// No description provided for @payoutAccountBankNone.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy ngân hàng'**
  String get payoutAccountBankNone;

  /// No description provided for @payoutAccountNumber.
  ///
  /// In vi, this message translates to:
  /// **'Số tài khoản'**
  String get payoutAccountNumber;

  /// No description provided for @payoutAccountSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu tài khoản'**
  String get payoutAccountSave;

  /// No description provided for @payoutAccountHint.
  ///
  /// In vi, this message translates to:
  /// **'Tên chủ tài khoản do ngân hàng trả về, bạn không cần gõ. Số tài khoản được mã hoá, chỉ hiện 4 số cuối.'**
  String get payoutAccountHint;

  /// No description provided for @payoutAccountMasked.
  ///
  /// In vi, this message translates to:
  /// **'•••• {last4}'**
  String payoutAccountMasked(String last4);

  /// No description provided for @payoutAccountChange.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tài khoản'**
  String get payoutAccountChange;

  /// No description provided for @payoutAccountNumberError.
  ///
  /// In vi, this message translates to:
  /// **'Số tài khoản gồm 6–20 chữ số'**
  String get payoutAccountNumberError;

  /// No description provided for @payoutAccountSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu tài khoản nhận tiền'**
  String get payoutAccountSaved;

  /// No description provided for @payoutAccountSaveError.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được. Thử lại'**
  String get payoutAccountSaveError;

  /// No description provided for @payoutAccountBusy.
  ///
  /// In vi, this message translates to:
  /// **'Đang chuyển một lô tiền, thử lại sau ít phút'**
  String get payoutAccountBusy;

  /// No description provided for @payoutAccountIntroChange.
  ///
  /// In vi, this message translates to:
  /// **'Đang dùng {bank} •••• {last4}. Nhập tài khoản mới đứng tên bạn, tiền sẽ chi tự động vào đây.'**
  String payoutAccountIntroChange(String bank, String last4);

  /// No description provided for @payoutAccountChangeNote.
  ///
  /// In vi, this message translates to:
  /// **'Đổi tài khoản cần OTP và có hiệu lực sau 72 giờ; trong lúc đó tạm dừng chi. Tài khoản cũ sẽ nhận thông báo.'**
  String get payoutAccountChangeNote;

  /// No description provided for @payoutAccountSameAccount.
  ///
  /// In vi, this message translates to:
  /// **'Đây đã là tài khoản đang dùng'**
  String get payoutAccountSameAccount;

  /// No description provided for @payoutLookupLoading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tra tên chủ tài khoản…'**
  String get payoutLookupLoading;

  /// No description provided for @payoutLookupMatched.
  ///
  /// In vi, this message translates to:
  /// **'Khớp tên đã xác minh'**
  String get payoutLookupMatched;

  /// No description provided for @payoutLookupMismatch.
  ///
  /// In vi, this message translates to:
  /// **'Không khớp'**
  String get payoutLookupMismatch;

  /// No description provided for @payoutLookupMismatchTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tên chủ tài khoản không khớp tên đã xác minh ({name})'**
  String payoutLookupMismatchTitle(String name);

  /// No description provided for @payoutLookupMismatchBody.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ chi tiền vào tài khoản đứng tên bạn. Kiểm tra lại ngân hàng và số tài khoản.'**
  String get payoutLookupMismatchBody;

  /// No description provided for @payoutLookupReview.
  ///
  /// In vi, this message translates to:
  /// **'Ngân hàng chưa hỗ trợ tra tên'**
  String get payoutLookupReview;

  /// No description provided for @payoutLookupReviewSub.
  ///
  /// In vi, this message translates to:
  /// **'Staff đối chiếu tên trước lần chi đầu'**
  String get payoutLookupReviewSub;

  /// No description provided for @payoutLookupNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy tài khoản. Kiểm tra lại số tài khoản.'**
  String get payoutLookupNotFound;

  /// No description provided for @payoutLookupUnverifiable.
  ///
  /// In vi, this message translates to:
  /// **'Cần xác minh danh tính trước khi thêm tài khoản ở ngân hàng này'**
  String get payoutLookupUnverifiable;

  /// No description provided for @payoutLookupLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã tra quá nhiều lần hôm nay. Thử lại vào ngày mai.'**
  String get payoutLookupLimit;

  /// No description provided for @payoutLookupError.
  ///
  /// In vi, this message translates to:
  /// **'Không tra được tên. Thử lại'**
  String get payoutLookupError;

  /// No description provided for @payoutOtpTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã xác nhận'**
  String get payoutOtpTitle;

  /// No description provided for @payoutOtpBody.
  ///
  /// In vi, this message translates to:
  /// **'Mã 6 số đã gửi tới số điện thoại •••• {last4}. Mã có hiệu lực 5 phút.'**
  String payoutOtpBody(String last4);

  /// No description provided for @payoutOtpField.
  ///
  /// In vi, this message translates to:
  /// **'Mã OTP'**
  String get payoutOtpField;

  /// No description provided for @payoutOtpConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận đổi tài khoản'**
  String get payoutOtpConfirm;

  /// No description provided for @payoutOtpResend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại mã'**
  String get payoutOtpResend;

  /// No description provided for @payoutOtpResendIn.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại sau {seconds} giây'**
  String payoutOtpResendIn(int seconds);

  /// No description provided for @payoutOtpNote.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản mới có hiệu lực sau 72 giờ; trong lúc đó tạm dừng chi.'**
  String get payoutOtpNote;

  /// No description provided for @payoutOtpWrong.
  ///
  /// In vi, this message translates to:
  /// **'Mã chưa đúng. Kiểm tra lại tin nhắn'**
  String get payoutOtpWrong;

  /// No description provided for @payoutOtpExpired.
  ///
  /// In vi, this message translates to:
  /// **'Mã đã hết hạn. Gửi lại mã mới'**
  String get payoutOtpExpired;

  /// No description provided for @payoutOtpTooMany.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã nhập sai quá nhiều lần. Gửi lại mã mới'**
  String get payoutOtpTooMany;

  /// No description provided for @payoutOtpLimit.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi quá nhiều mã hôm nay. Thử lại vào ngày mai.'**
  String get payoutOtpLimit;

  /// No description provided for @payoutPhoneRequired.
  ///
  /// In vi, this message translates to:
  /// **'Cần số điện thoại trong hồ sơ để nhận mã'**
  String get payoutPhoneRequired;

  /// No description provided for @payoutOtpUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đổi được tài khoản lúc này. Liên hệ hỗ trợ'**
  String get payoutOtpUnavailable;

  /// No description provided for @payoutAccountPendingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản mới có hiệu lực lúc {time}'**
  String payoutAccountPendingTitle(String time);

  /// No description provided for @payoutAccountPendingBody.
  ///
  /// In vi, this message translates to:
  /// **'Trong lúc chờ, tạm dừng chi. Lần chi đầu vào tài khoản mới do staff duyệt.'**
  String get payoutAccountPendingBody;

  /// No description provided for @payoutAccountPendingBadge.
  ///
  /// In vi, this message translates to:
  /// **'Chờ hiệu lực'**
  String get payoutAccountPendingBadge;

  /// No description provided for @payoutAccountReviewNote.
  ///
  /// In vi, this message translates to:
  /// **'Staff sẽ đối chiếu tên chủ tài khoản trước lần chi đầu.'**
  String get payoutAccountReviewNote;

  /// No description provided for @payoutAccountChangeSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã đổi tài khoản. Có hiệu lực sau 72 giờ'**
  String get payoutAccountChangeSaved;

  /// No description provided for @reauthTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận lại để tiếp tục'**
  String get reauthTitle;

  /// No description provided for @reauthBody.
  ///
  /// In vi, this message translates to:
  /// **'Vì an toàn, hãy đăng nhập lại trước khi tiếp tục.'**
  String get reauthBody;

  /// No description provided for @reauthPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get reauthPassword;

  /// No description provided for @reauthGo.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get reauthGo;

  /// No description provided for @reauthWrong.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu chưa đúng'**
  String get reauthWrong;

  /// No description provided for @eventHostPlatform.
  ///
  /// In vi, this message translates to:
  /// **'Do ứng dụng tổ chức'**
  String get eventHostPlatform;

  /// No description provided for @eventsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện'**
  String get eventsTitle;

  /// No description provided for @eventsAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get eventsAll;

  /// No description provided for @eventsSortSoonest.
  ///
  /// In vi, this message translates to:
  /// **'Sớm nhất'**
  String get eventsSortSoonest;

  /// No description provided for @eventsSortNear.
  ///
  /// In vi, this message translates to:
  /// **'Gần tôi'**
  String get eventsSortNear;

  /// No description provided for @eventsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có sự kiện'**
  String get eventsEmpty;

  /// No description provided for @eventsEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện chụp ảnh mới sẽ hiện ở đây.'**
  String get eventsEmptyBody;

  /// No description provided for @eventsCreate.
  ///
  /// In vi, this message translates to:
  /// **'Tạo sự kiện'**
  String get eventsCreate;

  /// No description provided for @eventsNeedArea.
  ///
  /// In vi, this message translates to:
  /// **'Chọn khu vực để xem sự kiện gần bạn'**
  String get eventsNeedArea;

  /// No description provided for @eventsMyTickets.
  ///
  /// In vi, this message translates to:
  /// **'Vé của tôi'**
  String get eventsMyTickets;

  /// No description provided for @eventJoin.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký tham gia'**
  String get eventJoin;

  /// No description provided for @eventPerPerson.
  ///
  /// In vi, this message translates to:
  /// **'mỗi người'**
  String get eventPerPerson;

  /// No description provided for @eventViewTicket.
  ///
  /// In vi, this message translates to:
  /// **'Xem vé'**
  String get eventViewTicket;

  /// No description provided for @eventManage.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý'**
  String get eventManage;

  /// No description provided for @eventCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện đã huỷ'**
  String get eventCancelled;

  /// No description provided for @eventEnded.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện đã kết thúc'**
  String get eventEnded;

  /// No description provided for @eventClosed.
  ///
  /// In vi, this message translates to:
  /// **'Đã đóng đăng ký'**
  String get eventClosed;

  /// No description provided for @eventPaymentsSoon.
  ///
  /// In vi, this message translates to:
  /// **'Sắp mở thanh toán'**
  String get eventPaymentsSoon;

  /// No description provided for @eventTabInfo.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin'**
  String get eventTabInfo;

  /// No description provided for @eventTabTimeline.
  ///
  /// In vi, this message translates to:
  /// **'Timeline'**
  String get eventTabTimeline;

  /// No description provided for @eventTabChat.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm chat'**
  String get eventTabChat;

  /// No description provided for @eventHostRole.
  ///
  /// In vi, this message translates to:
  /// **'Chủ sự kiện'**
  String get eventHostRole;

  /// No description provided for @eventProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ'**
  String get eventProfile;

  /// No description provided for @eventMeetingPoint.
  ///
  /// In vi, this message translates to:
  /// **'Điểm hẹn: {place}'**
  String eventMeetingPoint(String place);

  /// No description provided for @eventCapacityLeft.
  ///
  /// In vi, this message translates to:
  /// **'Còn {n} chỗ'**
  String eventCapacityLeft(int n);

  /// No description provided for @eventGone.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện không còn'**
  String get eventGone;

  /// No description provided for @eventGoneBody.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện này đã bị xoá hoặc chưa được đăng.'**
  String get eventGoneBody;

  /// No description provided for @eventLinkCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép liên kết'**
  String get eventLinkCopied;

  /// No description provided for @eventShareTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ sự kiện'**
  String get eventShareTooltip;

  /// No description provided for @eventWeekdayLong.
  ///
  /// In vi, this message translates to:
  /// **'{weekday, select, 1{Thứ hai} 2{Thứ ba} 3{Thứ tư} 4{Thứ năm} 5{Thứ sáu} 6{Thứ bảy} other{Chủ nhật}}'**
  String eventWeekdayLong(String weekday);

  /// No description provided for @eventFaqTitle.
  ///
  /// In vi, this message translates to:
  /// **'Câu hỏi thường gặp'**
  String get eventFaqTitle;

  /// No description provided for @eventSupportLine.
  ///
  /// In vi, this message translates to:
  /// **'Cần hỏi thêm? Gửi email tới {email}'**
  String eventSupportLine(String email);

  /// No description provided for @eventChatLocked.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký để vào nhóm'**
  String get eventChatLocked;

  /// No description provided for @eventChatLockedBody.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ người đã đăng ký mới vào được nhóm chat của sự kiện.'**
  String get eventChatLockedBody;

  /// No description provided for @eventChatSoon.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm chat sắp mở'**
  String get eventChatSoon;

  /// No description provided for @eventTimelineSoon.
  ///
  /// In vi, this message translates to:
  /// **'Timeline sắp mở'**
  String get eventTimelineSoon;

  /// No description provided for @eventsManage.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện của tôi'**
  String get eventsManage;

  /// No description provided for @eventRegisterTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký tham gia'**
  String get eventRegisterTitle;

  /// No description provided for @registerTickets.
  ///
  /// In vi, this message translates to:
  /// **'Số vé'**
  String get registerTickets;

  /// No description provided for @registerTicketsHint.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 4 vé, còn {n} chỗ'**
  String registerTicketsHint(int n);

  /// No description provided for @registerName.
  ///
  /// In vi, this message translates to:
  /// **'Họ tên người tham gia'**
  String get registerName;

  /// No description provided for @registerNameError.
  ///
  /// In vi, this message translates to:
  /// **'Nhập họ tên, tối đa 60 ký tự'**
  String get registerNameError;

  /// No description provided for @registerPhone.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại'**
  String get registerPhone;

  /// No description provided for @registerChangePhone.
  ///
  /// In vi, this message translates to:
  /// **'Đổi'**
  String get registerChangePhone;

  /// No description provided for @registerFree.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận đăng ký'**
  String get registerFree;

  /// No description provided for @registerSoldOut.
  ///
  /// In vi, this message translates to:
  /// **'Hết chỗ'**
  String get registerSoldOut;

  /// No description provided for @registerDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng ký'**
  String get registerDone;

  /// No description provided for @registerOpenChat.
  ///
  /// In vi, this message translates to:
  /// **'Vào nhóm chat'**
  String get registerOpenChat;

  /// No description provided for @registerError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đăng ký được. Kiểm tra mạng rồi thử lại.'**
  String get registerError;

  /// No description provided for @registerLess.
  ///
  /// In vi, this message translates to:
  /// **'Bớt một vé'**
  String get registerLess;

  /// No description provided for @registerMore.
  ///
  /// In vi, this message translates to:
  /// **'Thêm một vé'**
  String get registerMore;

  /// No description provided for @ticketsTab.
  ///
  /// In vi, this message translates to:
  /// **'Vé'**
  String get ticketsTab;

  /// No description provided for @bookingsTabShoots.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp'**
  String get bookingsTabShoots;

  /// No description provided for @ticketCode.
  ///
  /// In vi, this message translates to:
  /// **'Mã vé'**
  String get ticketCode;

  /// No description provided for @ticketCancelRefund.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ vé · hoàn {pct}%'**
  String ticketCancelRefund(int pct);

  /// No description provided for @ticketCancelNoRefund.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ vé · không hoàn tiền'**
  String get ticketCancelNoRefund;

  /// No description provided for @ticketAttended.
  ///
  /// In vi, this message translates to:
  /// **'Đã tham gia'**
  String get ticketAttended;

  /// No description provided for @ticketRefunded.
  ///
  /// In vi, this message translates to:
  /// **'Đã hoàn tiền'**
  String get ticketRefunded;

  /// No description provided for @ticketRefunding.
  ///
  /// In vi, this message translates to:
  /// **'Đang hoàn'**
  String get ticketRefunding;

  /// No description provided for @ticketShowHint.
  ///
  /// In vi, this message translates to:
  /// **'Đưa mã này cho chủ sự kiện khi đến điểm hẹn.'**
  String get ticketShowHint;

  /// No description provided for @ticketsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có vé sự kiện'**
  String get ticketsEmpty;

  /// No description provided for @ticketsBrowse.
  ///
  /// In vi, this message translates to:
  /// **'Xem sự kiện'**
  String get ticketsBrowse;

  /// No description provided for @ticketCancelConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ vé {event}?'**
  String ticketCancelConfirmTitle(String event);

  /// No description provided for @ticketCancelFreeBody.
  ///
  /// In vi, this message translates to:
  /// **'Chỗ của bạn sẽ được nhả cho người khác.'**
  String get ticketCancelFreeBody;

  /// No description provided for @ticketCancelRefundBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn được hoàn {pct}% tiền vé.'**
  String ticketCancelRefundBody(int pct);

  /// No description provided for @ticketCancelNoRefundBody.
  ///
  /// In vi, this message translates to:
  /// **'Còn dưới 48 giờ nên không được hoàn tiền vé. Tiền vé được giữ tới khi sự kiện kết thúc.'**
  String get ticketCancelNoRefundBody;

  /// No description provided for @ticketKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ vé'**
  String get ticketKeep;

  /// No description provided for @ticketCancelDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ vé'**
  String get ticketCancelDone;

  /// No description provided for @ticketCancelUsed.
  ///
  /// In vi, this message translates to:
  /// **'Vé đã dùng, không huỷ được'**
  String get ticketCancelUsed;

  /// No description provided for @ticketQrClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get ticketQrClose;

  /// No description provided for @createEventTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo sự kiện'**
  String get createEventTitle;

  /// No description provided for @createEventInfo.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin sự kiện'**
  String get createEventInfo;

  /// No description provided for @createEventCover.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh bìa 16:10'**
  String get createEventCover;

  /// No description provided for @createEventCoverChange.
  ///
  /// In vi, this message translates to:
  /// **'Đổi ảnh bìa'**
  String get createEventCoverChange;

  /// No description provided for @createEventName.
  ///
  /// In vi, this message translates to:
  /// **'Tên sự kiện'**
  String get createEventName;

  /// No description provided for @createEventNameRequired.
  ///
  /// In vi, this message translates to:
  /// **'Tên sự kiện · bắt buộc'**
  String get createEventNameRequired;

  /// No description provided for @createEventType.
  ///
  /// In vi, this message translates to:
  /// **'Loại sự kiện'**
  String get createEventType;

  /// No description provided for @createEventDesc.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả'**
  String get createEventDesc;

  /// No description provided for @createEventHost.
  ///
  /// In vi, this message translates to:
  /// **'Tổ chức bởi'**
  String get createEventHost;

  /// No description provided for @createEventHostPlatform.
  ///
  /// In vi, this message translates to:
  /// **'Nền tảng'**
  String get createEventHostPlatform;

  /// No description provided for @createEventHostLater.
  ///
  /// In vi, this message translates to:
  /// **'Tổ chức hộ một nhiếp ảnh gia sẽ có sau.'**
  String get createEventHostLater;

  /// No description provided for @createEventContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get createEventContinue;

  /// No description provided for @createEventSaveDraftAsk.
  ///
  /// In vi, this message translates to:
  /// **'Lưu nháp?'**
  String get createEventSaveDraftAsk;

  /// No description provided for @createEventDraftKeep.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get createEventDraftKeep;

  /// No description provided for @createEventDraftDiscard.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ'**
  String get createEventDraftDiscard;

  /// No description provided for @createEventSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Lịch và vé'**
  String get createEventSchedule;

  /// No description provided for @createEventDay.
  ///
  /// In vi, this message translates to:
  /// **'Ngày'**
  String get createEventDay;

  /// No description provided for @createEventStart.
  ///
  /// In vi, this message translates to:
  /// **'Giờ bắt đầu'**
  String get createEventStart;

  /// No description provided for @createEventEnd.
  ///
  /// In vi, this message translates to:
  /// **'Kết thúc'**
  String get createEventEnd;

  /// No description provided for @createEventCapacity.
  ///
  /// In vi, this message translates to:
  /// **'Sức chứa'**
  String get createEventCapacity;

  /// No description provided for @createEventCapacityUnit.
  ///
  /// In vi, this message translates to:
  /// **'người'**
  String get createEventCapacityUnit;

  /// No description provided for @createEventPlace.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm'**
  String get createEventPlace;

  /// No description provided for @createEventMeeting.
  ///
  /// In vi, this message translates to:
  /// **'Điểm hẹn'**
  String get createEventMeeting;

  /// No description provided for @createEventArea.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực'**
  String get createEventArea;

  /// No description provided for @createEventAreaPick.
  ///
  /// In vi, this message translates to:
  /// **'Chọn khu vực'**
  String get createEventAreaPick;

  /// No description provided for @createEventUseLocation.
  ///
  /// In vi, this message translates to:
  /// **'Dùng vị trí hiện tại'**
  String get createEventUseLocation;

  /// No description provided for @createEventLocationUsed.
  ///
  /// In vi, this message translates to:
  /// **'Đã lấy vị trí hiện tại'**
  String get createEventLocationUsed;

  /// No description provided for @createEventHashtag.
  ///
  /// In vi, this message translates to:
  /// **'Hashtag sự kiện'**
  String get createEventHashtag;

  /// No description provided for @createEventHashtagTaken.
  ///
  /// In vi, this message translates to:
  /// **'Hashtag này đã có sự kiện khác dùng'**
  String get createEventHashtagTaken;

  /// No description provided for @createEventPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá mỗi người (₫)'**
  String get createEventPrice;

  /// No description provided for @createEventDeadline.
  ///
  /// In vi, this message translates to:
  /// **'Hạn đăng ký'**
  String get createEventDeadline;

  /// No description provided for @createEventDeadlineAuto.
  ///
  /// In vi, this message translates to:
  /// **'Tự động'**
  String get createEventDeadlineAuto;

  /// No description provided for @createEventFreeHint.
  ///
  /// In vi, this message translates to:
  /// **'Để giá bằng 0 nếu không thu phí.'**
  String get createEventFreeHint;

  /// No description provided for @createEventEscrowHint.
  ///
  /// In vi, this message translates to:
  /// **'Tiền vé được giữ trên ứng dụng và chuyển cho bạn sau khi sự kiện kết thúc.'**
  String get createEventEscrowHint;

  /// No description provided for @createEventPreview.
  ///
  /// In vi, this message translates to:
  /// **'Xem trước'**
  String get createEventPreview;

  /// No description provided for @createEventSaveDraft.
  ///
  /// In vi, this message translates to:
  /// **'Lưu nháp'**
  String get createEventSaveDraft;

  /// No description provided for @createEventPublish.
  ///
  /// In vi, this message translates to:
  /// **'Đăng sự kiện'**
  String get createEventPublish;

  /// No description provided for @createEventPublished.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng sự kiện'**
  String get createEventPublished;

  /// No description provided for @createEventDraftSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu nháp'**
  String get createEventDraftSaved;

  /// No description provided for @createEventDayTaken.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã có lịch hôm đó'**
  String get createEventDayTaken;

  /// No description provided for @createEventErrorSummary.
  ///
  /// In vi, this message translates to:
  /// **'Cần sửa {n} mục trước khi đăng'**
  String createEventErrorSummary(int n);

  /// No description provided for @createEventPickDay.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày'**
  String get createEventPickDay;

  /// No description provided for @createEventPickTime.
  ///
  /// In vi, this message translates to:
  /// **'Chọn giờ'**
  String get createEventPickTime;

  /// No description provided for @createEventErrCover.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh bìa cho sự kiện'**
  String get createEventErrCover;

  /// No description provided for @createEventErrTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên sự kiện'**
  String get createEventErrTitle;

  /// No description provided for @createEventErrTitleLong.
  ///
  /// In vi, this message translates to:
  /// **'Tên sự kiện tối đa 80 ký tự'**
  String get createEventErrTitleLong;

  /// No description provided for @createEventErrType.
  ///
  /// In vi, this message translates to:
  /// **'Chọn loại sự kiện'**
  String get createEventErrType;

  /// No description provided for @createEventErrDescLong.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả tối đa 1000 ký tự'**
  String get createEventErrDescLong;

  /// No description provided for @createEventErrDay.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày diễn ra'**
  String get createEventErrDay;

  /// No description provided for @createEventErrStart.
  ///
  /// In vi, this message translates to:
  /// **'Chọn giờ bắt đầu'**
  String get createEventErrStart;

  /// No description provided for @createEventErrEnd.
  ///
  /// In vi, this message translates to:
  /// **'Chọn giờ kết thúc'**
  String get createEventErrEnd;

  /// No description provided for @createEventErrEndBeforeStart.
  ///
  /// In vi, this message translates to:
  /// **'Giờ kết thúc phải sau giờ bắt đầu'**
  String get createEventErrEndBeforeStart;

  /// No description provided for @createEventErrSameDay.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện diễn ra trong một ngày'**
  String get createEventErrSameDay;

  /// No description provided for @createEventErrStartSoon.
  ///
  /// In vi, this message translates to:
  /// **'Giờ bắt đầu phải sau bây giờ ít nhất 2 giờ'**
  String get createEventErrStartSoon;

  /// No description provided for @createEventErrCapacity.
  ///
  /// In vi, this message translates to:
  /// **'Sức chứa từ 1 đến 500 người'**
  String get createEventErrCapacity;

  /// No description provided for @createEventErrPlace.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên địa điểm'**
  String get createEventErrPlace;

  /// No description provided for @createEventErrPlacePoint.
  ///
  /// In vi, this message translates to:
  /// **'Chọn khu vực hoặc dùng vị trí hiện tại'**
  String get createEventErrPlacePoint;

  /// No description provided for @createEventErrPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá tiền là bội số của 1.000₫, tối đa 100.000.000₫'**
  String get createEventErrPrice;

  /// No description provided for @createEventErrPriceRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập giá, để 0 nếu không thu phí'**
  String get createEventErrPriceRequired;

  /// No description provided for @createEventErrDeadline.
  ///
  /// In vi, this message translates to:
  /// **'Hạn đăng ký phải trước giờ bắt đầu'**
  String get createEventErrDeadline;

  /// No description provided for @createEventErrHashtag.
  ///
  /// In vi, this message translates to:
  /// **'Hashtag gồm 3–40 chữ không dấu hoặc số'**
  String get createEventErrHashtag;

  /// No description provided for @createEventFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không đăng được sự kiện. Kiểm tra mạng rồi thử lại.'**
  String get createEventFailed;

  /// No description provided for @createEventSaveFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được nháp. Kiểm tra mạng rồi thử lại.'**
  String get createEventSaveFailed;

  /// No description provided for @createEventCoverFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được ảnh bìa. Thử lại nhé.'**
  String get createEventCoverFailed;

  /// No description provided for @createEventSetupTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thiện hồ sơ để tạo sự kiện'**
  String get createEventSetupTitle;

  /// No description provided for @createEventSetupBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn cần hoàn tất hồ sơ nhiếp ảnh gia trước khi tổ chức sự kiện.'**
  String get createEventSetupBody;

  /// No description provided for @createEventSetupCta.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thiện hồ sơ'**
  String get createEventSetupCta;

  /// No description provided for @createEventNotAllowed.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ nhiếp ảnh gia và nhân viên mới tạo được sự kiện.'**
  String get createEventNotAllowed;

  /// No description provided for @eventStatusDraft.
  ///
  /// In vi, this message translates to:
  /// **'Nháp'**
  String get eventStatusDraft;

  /// No description provided for @eventStatusOpen.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở'**
  String get eventStatusOpen;

  /// No description provided for @eventStatusFull.
  ///
  /// In vi, this message translates to:
  /// **'Hết chỗ'**
  String get eventStatusFull;

  /// No description provided for @eventStatusClosed.
  ///
  /// In vi, this message translates to:
  /// **'Đã đóng'**
  String get eventStatusClosed;

  /// No description provided for @eventStatusCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ'**
  String get eventStatusCancelled;

  /// No description provided for @eventStatusCompleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã kết thúc'**
  String get eventStatusCompleted;

  /// No description provided for @manageTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý sự kiện'**
  String get manageTitle;

  /// No description provided for @manageRegistered.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng ký'**
  String get manageRegistered;

  /// No description provided for @manageRevenue.
  ///
  /// In vi, this message translates to:
  /// **'Doanh thu'**
  String get manageRevenue;

  /// No description provided for @manageDaysLeft.
  ///
  /// In vi, this message translates to:
  /// **'Ngày còn lại'**
  String get manageDaysLeft;

  /// No description provided for @manageParticipants.
  ///
  /// In vi, this message translates to:
  /// **'Người tham gia'**
  String get manageParticipants;

  /// No description provided for @manageEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có người đăng ký'**
  String get manageEmpty;

  /// No description provided for @manageShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ sự kiện'**
  String get manageShare;

  /// No description provided for @manageViewPage.
  ///
  /// In vi, this message translates to:
  /// **'Xem trang sự kiện'**
  String get manageViewPage;

  /// No description provided for @manageBroadcast.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn nhóm'**
  String get manageBroadcast;

  /// No description provided for @manageBroadcastSoon.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn nhóm sắp mở'**
  String get manageBroadcastSoon;

  /// No description provided for @manageScan.
  ///
  /// In vi, this message translates to:
  /// **'Quét mã check‑in'**
  String get manageScan;

  /// No description provided for @manageCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ sự kiện · hoàn tiền mọi vé'**
  String get manageCancel;

  /// No description provided for @manageCancelTitle.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ sự kiện này?'**
  String get manageCancelTitle;

  /// No description provided for @manageCancelBody.
  ///
  /// In vi, this message translates to:
  /// **'{n} vé · hoàn {amount}'**
  String manageCancelBody(int n, String amount);

  /// No description provided for @manageNoRefund.
  ///
  /// In vi, this message translates to:
  /// **'Không có khoản hoàn'**
  String get manageNoRefund;

  /// No description provided for @manageCancelConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ sự kiện'**
  String get manageCancelConfirm;

  /// No description provided for @manageCancelKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ sự kiện'**
  String get manageCancelKeep;

  /// No description provided for @manageCancelDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ sự kiện'**
  String get manageCancelDone;

  /// No description provided for @manageCancelFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không huỷ được sự kiện. Thử lại nhé.'**
  String get manageCancelFailed;

  /// No description provided for @manageGone.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy sự kiện'**
  String get manageGone;

  /// No description provided for @managePaid.
  ///
  /// In vi, this message translates to:
  /// **'Đã trả'**
  String get managePaid;

  /// No description provided for @manageUnpaid.
  ///
  /// In vi, this message translates to:
  /// **'Chờ trả'**
  String get manageUnpaid;

  /// No description provided for @manageCheckedIn.
  ///
  /// In vi, this message translates to:
  /// **'Đã vào'**
  String get manageCheckedIn;

  /// No description provided for @manageTicketQty.
  ///
  /// In vi, this message translates to:
  /// **'{n} vé'**
  String manageTicketQty(int n);

  /// No description provided for @manageTicketCode.
  ///
  /// In vi, this message translates to:
  /// **'{n} vé · {code}'**
  String manageTicketCode(int n, String code);

  /// No description provided for @manageNoMoney.
  ///
  /// In vi, this message translates to:
  /// **'—'**
  String get manageNoMoney;

  /// No description provided for @manageScanClosed.
  ///
  /// In vi, this message translates to:
  /// **'Đã hết giờ check‑in'**
  String get manageScanClosed;

  /// No description provided for @manageInviteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời tổ chức sự kiện'**
  String get manageInviteTitle;

  /// No description provided for @manageInviteBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhân viên đã tạo sự kiện này cho bạn. Hãy trả lời trước {time}, quá hạn sự kiện sẽ bị huỷ.'**
  String manageInviteBody(String time);

  /// No description provided for @manageInviteAccept.
  ///
  /// In vi, this message translates to:
  /// **'Chấp nhận'**
  String get manageInviteAccept;

  /// No description provided for @manageInviteDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get manageInviteDecline;

  /// No description provided for @manageInviteAccepted.
  ///
  /// In vi, this message translates to:
  /// **'Đã chấp nhận, nhân viên sẽ đăng sự kiện'**
  String get manageInviteAccepted;

  /// No description provided for @manageInviteDeclined.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối lời mời'**
  String get manageInviteDeclined;

  /// No description provided for @manageInviteFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không gửi được câu trả lời. Thử lại nhé.'**
  String get manageInviteFailed;

  /// No description provided for @checkinOk.
  ///
  /// In vi, this message translates to:
  /// **'Đã vào · {name} · {count} vé'**
  String checkinOk(String name, int count);

  /// No description provided for @checkinInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Vé không hợp lệ'**
  String get checkinInvalid;

  /// No description provided for @checkinUsed.
  ///
  /// In vi, this message translates to:
  /// **'Vé đã dùng'**
  String get checkinUsed;

  /// No description provided for @checkinManual.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã vé'**
  String get checkinManual;

  /// No description provided for @checkinManualHint.
  ///
  /// In vi, this message translates to:
  /// **'Mã vé, ví dụ VE-7K2Q-0420'**
  String get checkinManualHint;

  /// No description provided for @checkinManualSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra'**
  String get checkinManualSubmit;

  /// No description provided for @checkinNext.
  ///
  /// In vi, this message translates to:
  /// **'Quét tiếp'**
  String get checkinNext;

  /// No description provided for @checkinScanTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quét mã vé'**
  String get checkinScanTitle;

  /// No description provided for @checkinCameraOff.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được camera. Nhập mã vé để check‑in.'**
  String get checkinCameraOff;

  /// No description provided for @checkinFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không check‑in được. Thử lại nhé.'**
  String get checkinFailed;

  /// No description provided for @myEventsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện của tôi'**
  String get myEventsTitle;

  /// No description provided for @myEventsDraft.
  ///
  /// In vi, this message translates to:
  /// **'Nháp'**
  String get myEventsDraft;

  /// No description provided for @myEventsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa tổ chức sự kiện nào'**
  String get myEventsEmpty;

  /// No description provided for @myEventsEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện bạn tạo sẽ hiện ở đây.'**
  String get myEventsEmptyBody;

  /// No description provided for @myEventsSeeAll.
  ///
  /// In vi, this message translates to:
  /// **'Xem tất cả'**
  String get myEventsSeeAll;

  /// No description provided for @settingsManageEvents.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý sự kiện'**
  String get settingsManageEvents;

  /// No description provided for @createPostTabPost.
  ///
  /// In vi, this message translates to:
  /// **'Bài đăng'**
  String get createPostTabPost;

  /// No description provided for @createPostTabEvent.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện'**
  String get createPostTabEvent;

  /// No description provided for @createEventLocationFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không lấy được vị trí. Hãy chọn khu vực nhé.'**
  String get createEventLocationFailed;

  /// No description provided for @createEventDeadlineReset.
  ///
  /// In vi, this message translates to:
  /// **'Dùng hạn tự động'**
  String get createEventDeadlineReset;

  /// S12.03: a scan, or the disabled scan button, before 00:00 VN on the event day (the server takes check-ins from then).
  ///
  /// In vi, this message translates to:
  /// **'Chưa tới ngày diễn ra. Check‑in mở từ 00:00 hôm đó.'**
  String get checkinNotYet;

  /// EventCard/DateBlock: spoken in place of the date of a draft whose day is not chosen yet.
  ///
  /// In vi, this message translates to:
  /// **'Chưa chọn ngày'**
  String get eventDateUnset;

  /// S11.05: how many visible posts the event timeline holds, next to the hashtag chip.
  ///
  /// In vi, this message translates to:
  /// **'{n} bài'**
  String timelineCount(int n);

  /// S11.05 bottom button; {tag} is the event hashtag with its #.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ảnh với {tag}'**
  String timelinePost(String tag);

  /// No description provided for @timelineEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ảnh nào. Hãy là người đầu tiên chia sẻ!'**
  String get timelineEmpty;

  /// No description provided for @timelinePending.
  ///
  /// In vi, this message translates to:
  /// **'Chờ duyệt'**
  String get timelinePending;

  /// No description provided for @timelineVisibleTab.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng'**
  String get timelineVisibleTab;

  /// No description provided for @timelinePendingEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không có bài nào chờ duyệt.'**
  String get timelinePendingEmpty;

  /// No description provided for @timelineClosed.
  ///
  /// In vi, this message translates to:
  /// **'Timeline đã đóng đăng mới'**
  String get timelineClosed;

  /// No description provided for @timelineHide.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn khỏi timeline'**
  String get timelineHide;

  /// No description provided for @timelineApprove.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt'**
  String get timelineApprove;

  /// No description provided for @timelineReport.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo'**
  String get timelineReport;

  /// No description provided for @timelineHostSuffix.
  ///
  /// In vi, this message translates to:
  /// **'chủ sự kiện'**
  String get timelineHostSuffix;

  /// No description provided for @timelineModerateFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thực hiện được. Thử lại nhé.'**
  String get timelineModerateFailed;

  /// No description provided for @timelineItemLabel.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh của {name}'**
  String timelineItemLabel(String name);

  /// No description provided for @timelineMenuHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhấn giữ để mở menu'**
  String get timelineMenuHint;

  /// No description provided for @shareTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ ảnh sự kiện'**
  String get shareTitle;

  /// No description provided for @shareSend.
  ///
  /// In vi, this message translates to:
  /// **'Đăng'**
  String get shareSend;

  /// No description provided for @shareCaptionHint.
  ///
  /// In vi, this message translates to:
  /// **'Viết chú thích…'**
  String get shareCaptionHint;

  /// No description provided for @shareFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không đăng được ảnh. Kiểm tra mạng rồi thử lại.'**
  String get shareFailed;

  /// No description provided for @shareClosed.
  ///
  /// In vi, this message translates to:
  /// **'Timeline đã đóng đăng mới.'**
  String get shareClosed;

  /// No description provided for @shareDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng lên timeline'**
  String get shareDone;

  /// No description provided for @shareDiscardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ bài đang soạn?'**
  String get shareDiscardTitle;

  /// No description provided for @shareKeepEditing.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục soạn'**
  String get shareKeepEditing;

  /// S11.06 app bar subtitle.
  ///
  /// In vi, this message translates to:
  /// **'{n} thành viên'**
  String chatMembers(int n);

  /// No description provided for @chatPinned.
  ///
  /// In vi, this message translates to:
  /// **'Ghim'**
  String get chatPinned;

  /// No description provided for @eventChatInput.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn cho nhóm…'**
  String get eventChatInput;

  /// No description provided for @eventChatClosed.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm đã đóng'**
  String get eventChatClosed;

  /// No description provided for @chatMutedNote.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang bị tắt tiếng trong nhóm'**
  String get chatMutedNote;

  /// No description provided for @chatModOnly.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ điều hành được nhắn'**
  String get chatModOnly;

  /// No description provided for @chatJoined.
  ///
  /// In vi, this message translates to:
  /// **'{name} đã vào nhóm'**
  String chatJoined(String name);

  /// No description provided for @chatPin.
  ///
  /// In vi, this message translates to:
  /// **'Ghim'**
  String get chatPin;

  /// No description provided for @chatUnpin.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ghim'**
  String get chatUnpin;

  /// No description provided for @chatDelete.
  ///
  /// In vi, this message translates to:
  /// **'Xoá'**
  String get chatDelete;

  /// No description provided for @chatDeleted.
  ///
  /// In vi, this message translates to:
  /// **'Tin nhắn đã bị xoá'**
  String get chatDeleted;

  /// No description provided for @chatMute24h.
  ///
  /// In vi, this message translates to:
  /// **'Tắt tiếng 24 giờ'**
  String get chatMute24h;

  /// No description provided for @chatUnmute.
  ///
  /// In vi, this message translates to:
  /// **'Bật tiếng'**
  String get chatUnmute;

  /// No description provided for @chatRemove.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ khỏi nhóm'**
  String get chatRemove;

  /// No description provided for @chatRemoveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ {name} khỏi nhóm?'**
  String chatRemoveTitle(String name);

  /// No description provided for @chatMemberList.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên'**
  String get chatMemberList;

  /// No description provided for @chatMemberModerator.
  ///
  /// In vi, this message translates to:
  /// **'Điều hành'**
  String get chatMemberModerator;

  /// No description provided for @chatMemberMuted.
  ///
  /// In vi, this message translates to:
  /// **'Đang bị tắt tiếng'**
  String get chatMemberMuted;

  /// No description provided for @chatMuteGroup.
  ///
  /// In vi, this message translates to:
  /// **'Tắt tiếng nhóm'**
  String get chatMuteGroup;

  /// No description provided for @chatUnmuteGroup.
  ///
  /// In vi, this message translates to:
  /// **'Bật tiếng nhóm'**
  String get chatUnmuteGroup;

  /// No description provided for @chatRateLimited.
  ///
  /// In vi, this message translates to:
  /// **'Bạn nhắn quá nhanh. Thử lại sau ít giây nhé.'**
  String get chatRateLimited;

  /// No description provided for @chatActionFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thực hiện được. Thử lại nhé.'**
  String get chatActionFailed;

  /// No description provided for @chatLockedAction.
  ///
  /// In vi, this message translates to:
  /// **'Xem sự kiện'**
  String get chatLockedAction;

  /// No description provided for @chatMessageOf.
  ///
  /// In vi, this message translates to:
  /// **'{name}: {text}'**
  String chatMessageOf(String name, String text);

  /// No description provided for @manageAnnounceTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ghim thông báo vào nhóm'**
  String get manageAnnounceTitle;

  /// No description provided for @manageAnnounceHint.
  ///
  /// In vi, this message translates to:
  /// **'Viết thông báo cho cả nhóm'**
  String get manageAnnounceHint;

  /// No description provided for @manageAnnounceSend.
  ///
  /// In vi, this message translates to:
  /// **'Ghim'**
  String get manageAnnounceSend;

  /// No description provided for @manageAnnounceDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã ghim thông báo vào nhóm'**
  String get manageAnnounceDone;

  /// No description provided for @manageAnnounceFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không ghim được thông báo. Thử lại nhé.'**
  String get manageAnnounceFailed;

  /// No description provided for @managePending.
  ///
  /// In vi, this message translates to:
  /// **'Bài chờ duyệt'**
  String get managePending;

  /// S02.02: the chip under the caption of a photo shared to an event.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện: {title}'**
  String postEventChip(String title);

  /// S11.06 member list: section header of the members a moderator removed (moderators only).
  ///
  /// In vi, this message translates to:
  /// **'Đã mời ra'**
  String get chatRemovedSection;

  /// S11.06 member list: moderator action that lifts a removal.
  ///
  /// In vi, this message translates to:
  /// **'Cho vào lại'**
  String get chatRestore;

  /// S11.06 member list: note under the Đã mời ra section.
  ///
  /// In vi, this message translates to:
  /// **'Vào lại ngay nếu còn vé; nếu không, khi mua vé mới.'**
  String get chatRestoreHint;

  /// S12.03: link at the right of the Người tham gia header; opens the check-in scanner.
  ///
  /// In vi, this message translates to:
  /// **'Check‑in'**
  String get manageCheckinLink;

  /// S11.03 paid: the total line of the money table.
  ///
  /// In vi, this message translates to:
  /// **'Tổng thanh toán'**
  String get registerTotal;

  /// S11.03 paid: tickets times the ticket price.
  ///
  /// In vi, this message translates to:
  /// **'{n} vé × {price}'**
  String registerLine(int n, String price);

  /// S11.03 paid: the primary button.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán {amount}'**
  String registerPay(String amount);

  /// No description provided for @registerHoldExpired.
  ///
  /// In vi, this message translates to:
  /// **'Chỗ giữ đã hết hạn'**
  String get registerHoldExpired;

  /// No description provided for @registerPolicy.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ trước 48 giờ hoàn 100%. Vé được giữ 10 phút trong lúc thanh toán.'**
  String get registerPolicy;

  /// No description provided for @escrowNoticeTicket.
  ///
  /// In vi, this message translates to:
  /// **'Tiền vé được giữ an toàn trên ứng dụng cho tới khi sự kiện kết thúc.'**
  String get escrowNoticeTicket;

  /// No description provided for @ticketPayContinue.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán tiếp'**
  String get ticketPayContinue;

  /// No description provided for @ticketHoldExpired.
  ///
  /// In vi, this message translates to:
  /// **'Hết hạn'**
  String get ticketHoldExpired;

  /// No description provided for @ticketRefundAmount.
  ///
  /// In vi, this message translates to:
  /// **'Bạn nhận lại {amount}'**
  String ticketRefundAmount(String amount);

  /// No description provided for @ticketNoRefund.
  ///
  /// In vi, this message translates to:
  /// **'Vé không được hoàn tiền khi huỷ trong vòng 48 giờ.'**
  String get ticketNoRefund;

  /// S11.03 (mock): pay by bank transfer QR.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển khoản QR'**
  String get payMethodBankQr;

  /// No description provided for @payMethodMomo.
  ///
  /// In vi, this message translates to:
  /// **'MoMo'**
  String get payMethodMomo;

  /// No description provided for @payMethodZaloPay.
  ///
  /// In vi, this message translates to:
  /// **'ZaloPay'**
  String get payMethodZaloPay;

  /// S04.03 (mock): sub-label of the bank QR option.
  ///
  /// In vi, this message translates to:
  /// **'Miễn phí · xác nhận ngay'**
  String get payMethodBankQrNote;

  /// S04.03: createPayment refused a 4th attempt for the booking (payment_attempts_exceeded).
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo QR 3 lần. Hãy đặt lại từ đầu.'**
  String get payAttemptsExceeded;

  /// Semantics label of the payment method group on S11.03.
  ///
  /// In vi, this message translates to:
  /// **'Phương thức thanh toán'**
  String get payMethodLabel;

  /// S11.04: a cancelled ticket whose payment came after the hold and was refunded.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ · đã hoàn tiền'**
  String get ticketCancelledRefunded;

  /// S11.04: as above while the refund is still on its way.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ · đang hoàn tiền'**
  String get ticketCancelledRefunding;

  /// Featured S11.01 card overlay: seats taken of the capacity, no spaces (mock).
  ///
  /// In vi, this message translates to:
  /// **'{registered}/{capacity} đã đăng ký'**
  String eventRegisteredOf(int registered, int capacity);

  /// No description provided for @createEventFaqHint.
  ///
  /// In vi, this message translates to:
  /// **'Hiện ở trang sự kiện để khách đọc trước khi đăng ký. Tối đa {max} câu.'**
  String createEventFaqHint(int max);

  /// No description provided for @createEventFaqQuestion.
  ///
  /// In vi, this message translates to:
  /// **'Câu hỏi {n}'**
  String createEventFaqQuestion(int n);

  /// No description provided for @createEventFaqAnswer.
  ///
  /// In vi, this message translates to:
  /// **'Trả lời'**
  String get createEventFaqAnswer;

  /// No description provided for @createEventFaqAdd.
  ///
  /// In vi, this message translates to:
  /// **'Thêm câu hỏi'**
  String get createEventFaqAdd;

  /// No description provided for @createEventFaqRemove.
  ///
  /// In vi, this message translates to:
  /// **'Xoá câu hỏi {n}'**
  String createEventFaqRemove(int n);

  /// No description provided for @createEventErrFaq.
  ///
  /// In vi, this message translates to:
  /// **'Nhập đủ cả câu hỏi và câu trả lời.'**
  String get createEventErrFaq;

  /// No description provided for @eventSpotLabel.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp · bắt buộc'**
  String get eventSpotLabel;

  /// No description provided for @eventSpotPlaceholder.
  ///
  /// In vi, this message translates to:
  /// **'Chọn điểm chụp'**
  String get eventSpotPlaceholder;

  /// No description provided for @eventSpotSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp'**
  String get eventSpotSheetTitle;

  /// No description provided for @eventSpotSheetHint.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện gắn điểm hiện ở trang điểm chụp và được tính vào độ hot.'**
  String get eventSpotSheetHint;

  /// No description provided for @eventSpotSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm điểm chụp'**
  String get eventSpotSearch;

  /// No description provided for @eventSpotClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get eventSpotClose;

  /// No description provided for @eventSpotNone.
  ///
  /// In vi, this message translates to:
  /// **'Không thuộc điểm chụp nào'**
  String get eventSpotNone;

  /// No description provided for @eventSpotNoneHint.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện không hiện ở trang điểm nào'**
  String get eventSpotNoneHint;

  /// No description provided for @eventSpotPick.
  ///
  /// In vi, this message translates to:
  /// **'Chọn {name}'**
  String eventSpotPick(String name);

  /// No description provided for @eventSpotPickNone.
  ///
  /// In vi, this message translates to:
  /// **'Không gắn điểm'**
  String get eventSpotPickNone;

  /// No description provided for @eventSpotNoMatch.
  ///
  /// In vi, this message translates to:
  /// **'Không có điểm chụp nào khớp.'**
  String get eventSpotNoMatch;

  /// No description provided for @eventSpotRequired.
  ///
  /// In vi, this message translates to:
  /// **'Chọn một điểm chụp, hoặc “Không thuộc điểm chụp nào”'**
  String get eventSpotRequired;

  /// No description provided for @eventSpotFar.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm nằm ngoài điểm chụp đã chọn. Sửa địa điểm hoặc chọn điểm khác.'**
  String get eventSpotFar;

  /// No description provided for @eventSpotArchived.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp này không còn nhận lịch mới. Chọn điểm khác.'**
  String get eventSpotArchived;

  /// No description provided for @eventSpotGone.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy điểm chụp này. Chọn điểm khác.'**
  String get eventSpotGone;

  /// No description provided for @postSpotChip.
  ///
  /// In vi, this message translates to:
  /// **'Gắn với {name}'**
  String postSpotChip(String name);

  /// No description provided for @postSpotChipRemove.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ gắn {name}'**
  String postSpotChipRemove(String name);

  /// No description provided for @bookNotAcceptingOrders.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia này chưa nhận đặt lịch.'**
  String get bookNotAcceptingOrders;

  /// S04: createBooking/createPayment refused because the customer and the photographer blocked each other (blocked).
  ///
  /// In vi, this message translates to:
  /// **'Không đặt lịch được với người này.'**
  String get bookingErrBlocked;

  /// No description provided for @savedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu'**
  String get savedTitle;

  /// No description provided for @savedTabPosts.
  ///
  /// In vi, this message translates to:
  /// **'Bài · {count}'**
  String savedTabPosts(int count);

  /// No description provided for @savedTabPhotographers.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia · {count}'**
  String savedTabPhotographers(int count);

  /// No description provided for @savedPostsEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu bài nào'**
  String get savedPostsEmptyTitle;

  /// No description provided for @savedPostsEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Bấm biểu tượng lưu trên ảnh để xem lại ở đây.'**
  String get savedPostsEmptyBody;

  /// No description provided for @savedPhotographersEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu nhiếp ảnh gia nào'**
  String get savedPhotographersEmptyTitle;

  /// No description provided for @savedPhotographersEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Bấm biểu tượng lưu trên hồ sơ nhiếp ảnh gia để so sánh và đặt lịch sau.'**
  String get savedPhotographersEmptyBody;

  /// No description provided for @savedUnsaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã bỏ lưu {name}'**
  String savedUnsaved(String name);

  /// No description provided for @savedUndo.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tác'**
  String get savedUndo;

  /// No description provided for @savedBook.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch'**
  String get savedBook;

  /// No description provided for @savedToggleOn.
  ///
  /// In vi, this message translates to:
  /// **'Lưu {name}'**
  String savedToggleOn(String name);

  /// No description provided for @savedToggleOff.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ lưu {name}'**
  String savedToggleOff(String name);

  /// No description provided for @followingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang theo dõi'**
  String get followingTitle;

  /// No description provided for @followingCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} nhiếp ảnh gia'**
  String followingCount(int count);

  /// No description provided for @followingButton.
  ///
  /// In vi, this message translates to:
  /// **'Đang theo dõi'**
  String get followingButton;

  /// No description provided for @followButton.
  ///
  /// In vi, this message translates to:
  /// **'Theo dõi'**
  String get followButton;

  /// No description provided for @followingUnfollowed.
  ///
  /// In vi, this message translates to:
  /// **'Đã bỏ theo dõi {name}'**
  String followingUnfollowed(String name);

  /// No description provided for @followingEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa theo dõi ai'**
  String get followingEmptyTitle;

  /// No description provided for @followingEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Theo dõi nhiếp ảnh gia để thấy bài mới của họ trước.'**
  String get followingEmptyBody;

  /// No description provided for @followingEmptyAction.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá'**
  String get followingEmptyAction;

  /// No description provided for @followersTitle.
  ///
  /// In vi, this message translates to:
  /// **'Người theo dõi'**
  String get followersTitle;

  /// No description provided for @followersCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} người theo dõi · chỉ bạn xem được danh sách này'**
  String followersCount(int count);

  /// No description provided for @followersSince.
  ///
  /// In vi, this message translates to:
  /// **'Theo dõi từ {date}'**
  String followersSince(String date);

  /// No description provided for @followersEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có người theo dõi'**
  String get followersEmptyTitle;

  /// No description provided for @followersEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Đăng bài thường xuyên để có thêm người theo dõi.'**
  String get followersEmptyBody;

  /// No description provided for @profileCountFollowers.
  ///
  /// In vi, this message translates to:
  /// **'người theo dõi'**
  String get profileCountFollowers;

  /// No description provided for @profileUnsavePhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ lưu nhiếp ảnh gia'**
  String get profileUnsavePhotographer;

  /// No description provided for @reasonFollowing.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang theo dõi'**
  String get reasonFollowing;

  /// No description provided for @socialToggleFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu được. Thử lại.'**
  String get socialToggleFailed;

  /// No description provided for @verifyPhoneTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh số điện thoại'**
  String get verifyPhoneTitle;

  /// No description provided for @verifyPhoneHeading.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số điện thoại của bạn'**
  String get verifyPhoneHeading;

  /// No description provided for @verifyPhoneBody.
  ///
  /// In vi, this message translates to:
  /// **'Chúng tôi gửi mã 6 số qua SMS. Số này dùng để liên hệ khi có đơn, không hiện công khai.'**
  String get verifyPhoneBody;

  /// No description provided for @verifyPhoneExample.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: 0912 345 678.'**
  String get verifyPhoneExample;

  /// No description provided for @verifyPhoneSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi mã'**
  String get verifyPhoneSend;

  /// No description provided for @verifyCodeHeading.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã 6 số'**
  String get verifyCodeHeading;

  /// No description provided for @verifyCodeSentTo.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi tới •••• {last4}'**
  String verifyCodeSentTo(String last4);

  /// No description provided for @verifyCodeResendIn.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại mã sau {time}'**
  String verifyCodeResendIn(String time);

  /// No description provided for @verifyCodeResend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại mã'**
  String get verifyCodeResend;

  /// No description provided for @verifyCodeChangePhone.
  ///
  /// In vi, this message translates to:
  /// **'Đổi số điện thoại'**
  String get verifyCodeChangePhone;

  /// No description provided for @verifyCodeConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get verifyCodeConfirm;

  /// No description provided for @verifyCodeWrong.
  ///
  /// In vi, this message translates to:
  /// **'Mã không đúng. Kiểm tra lại tin nhắn.'**
  String get verifyCodeWrong;

  /// No description provided for @verifyCodeExpired.
  ///
  /// In vi, this message translates to:
  /// **'Mã đã hết hạn. Bấm Gửi lại mã.'**
  String get verifyCodeExpired;

  /// No description provided for @verifyPhoneTooMany.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã thử quá nhiều lần. Thử lại sau ít phút.'**
  String get verifyPhoneTooMany;

  /// No description provided for @verifyPhoneInUse.
  ///
  /// In vi, this message translates to:
  /// **'Số này đã gắn với một tài khoản khác.'**
  String get verifyPhoneInUse;

  /// No description provided for @verifyPhoneInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại chưa đúng. Ví dụ: 0912 345 678.'**
  String get verifyPhoneInvalid;

  /// No description provided for @verifyPhoneDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác minh số điện thoại'**
  String get verifyPhoneDone;

  /// No description provided for @verifyStartTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu nhận đơn'**
  String get verifyStartTitle;

  /// No description provided for @verifyStepCounter.
  ///
  /// In vi, this message translates to:
  /// **'{n} / {total}'**
  String verifyStepCounter(int n, int total);

  /// No description provided for @verifyStartIntro.
  ///
  /// In vi, this message translates to:
  /// **'Làm từng bước, lưu lại tiến độ. Thoát giữa chừng thì lần sau làm tiếp từ bước đang dở.'**
  String get verifyStartIntro;

  /// No description provided for @verifyStepPhone.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại'**
  String get verifyStepPhone;

  /// No description provided for @verifyStepPhoneTodo.
  ///
  /// In vi, this message translates to:
  /// **'Nhận mã 6 số qua SMS'**
  String get verifyStepPhoneTodo;

  /// No description provided for @verifyStepPhoneDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác minh · •••• {last4}'**
  String verifyStepPhoneDone(String last4);

  /// S21.02 fee row title, amount already formatted (99.000₫).
  ///
  /// In vi, this message translates to:
  /// **'Phí xác minh {amount}'**
  String verifyStepFee(String amount);

  /// Subtitle of an individual's fee row: names the other kind's price, as the mock.
  ///
  /// In vi, this message translates to:
  /// **'Studio 299.000₫ · trả bằng QR hoặc ví'**
  String get verifyStepFeeTodoIndividual;

  /// Subtitle of a studio's fee row: names the other kind's price, as the mock.
  ///
  /// In vi, this message translates to:
  /// **'Thợ ảnh cá nhân 99.000₫ · trả bằng QR hoặc ví'**
  String get verifyStepFeeTodoStudio;

  /// No description provided for @verifyStepFeeDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã trả {amount}'**
  String verifyStepFeeDone(String amount);

  /// No description provided for @verifyFeeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Phí xác minh'**
  String get verifyFeeTitle;

  /// No description provided for @verifyFeeYouGet.
  ///
  /// In vi, this message translates to:
  /// **'Bạn nhận được'**
  String get verifyFeeYouGet;

  /// No description provided for @verifyFeeBenefitTick.
  ///
  /// In vi, this message translates to:
  /// **'Tích xanh cạnh tên trên hồ sơ'**
  String get verifyFeeBenefitTick;

  /// No description provided for @verifyFeeBenefitOrders.
  ///
  /// In vi, this message translates to:
  /// **'Nhận đơn đặt lịch và gửi báo giá'**
  String get verifyFeeBenefitOrders;

  /// No description provided for @verifyFeeBenefitReview.
  ///
  /// In vi, this message translates to:
  /// **'Staff duyệt trong 24 giờ'**
  String get verifyFeeBenefitReview;

  /// No description provided for @verifyFeeKindIndividual.
  ///
  /// In vi, this message translates to:
  /// **'Thợ ảnh cá nhân · studio 299.000₫'**
  String get verifyFeeKindIndividual;

  /// No description provided for @verifyFeeKindStudio.
  ///
  /// In vi, this message translates to:
  /// **'Studio · thợ ảnh cá nhân 99.000₫'**
  String get verifyFeeKindStudio;

  /// No description provided for @verifyFeeNoRefund.
  ///
  /// In vi, this message translates to:
  /// **'Phí không hoàn vì chi phí kiểm tra đã phát sinh; bị từ chối được gửi lại miễn phí 1 lần.'**
  String get verifyFeeNoRefund;

  /// No description provided for @verifyFeePay.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán {amount}'**
  String verifyFeePay(String amount);

  /// No description provided for @verifyFeePaid.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận phí xác minh'**
  String get verifyFeePaid;

  /// No description provided for @verifyFeeFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thanh toán được. Thử lại.'**
  String get verifyFeeFailed;

  /// No description provided for @verifyStepIdentity.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh danh tính'**
  String get verifyStepIdentity;

  /// No description provided for @verifyStepIdentityTodo.
  ///
  /// In vi, this message translates to:
  /// **'VNeID hoặc quét chip CCCD'**
  String get verifyStepIdentityTodo;

  /// No description provided for @verifyStepIdentityDoneVneid.
  ///
  /// In vi, this message translates to:
  /// **'Đã khớp qua VNeID'**
  String get verifyStepIdentityDoneVneid;

  /// No description provided for @verifyStepIdentityDoneNfc.
  ///
  /// In vi, this message translates to:
  /// **'Đã khớp qua chip CCCD'**
  String get verifyStepIdentityDoneNfc;

  /// No description provided for @verifyStepRules.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý quy định nhận việc'**
  String get verifyStepRules;

  /// No description provided for @verifyStepRulesTodo.
  ///
  /// In vi, this message translates to:
  /// **'5 điều chính và một dấu tích'**
  String get verifyStepRulesTodo;

  /// No description provided for @verifyStepRulesDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã đồng ý'**
  String get verifyStepRulesDone;

  /// No description provided for @verifyStateDone.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get verifyStateDone;

  /// No description provided for @verifyStateNow.
  ///
  /// In vi, this message translates to:
  /// **'Đang làm'**
  String get verifyStateNow;

  /// No description provided for @verifyStateTodo.
  ///
  /// In vi, this message translates to:
  /// **'Chưa làm'**
  String get verifyStateTodo;

  /// No description provided for @verifyStateFix.
  ///
  /// In vi, this message translates to:
  /// **'Cần sửa'**
  String get verifyStateFix;

  /// No description provided for @verifyStartNote.
  ///
  /// In vi, this message translates to:
  /// **'Xong {total} bước thì bấm \"Gửi duyệt\". Staff duyệt trong 24 giờ; được duyệt là có tích xanh và nhận đơn ngay.'**
  String verifyStartNote(int total);

  /// No description provided for @verifyContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get verifyContinue;

  /// No description provided for @verifySubmit.
  ///
  /// In vi, this message translates to:
  /// **'Gửi duyệt'**
  String get verifySubmit;

  /// An instant on today's Vietnamese date, e.g. 9:12 hôm nay (mock S21.02-pending).
  ///
  /// In vi, this message translates to:
  /// **'{time} hôm nay'**
  String verifyAtToday(String time);

  /// No description provided for @verifyAtTomorrow.
  ///
  /// In vi, this message translates to:
  /// **'{time} ngày mai'**
  String verifyAtTomorrow(String time);

  /// No description provided for @verifyAtDate.
  ///
  /// In vi, this message translates to:
  /// **'{time} ngày {date}'**
  String verifyAtDate(String time, String date);

  /// No description provided for @verifyRulesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quy định nhận việc'**
  String get verifyRulesTitle;

  /// No description provided for @verifyRulesIntro.
  ///
  /// In vi, this message translates to:
  /// **'Đọc 5 điều chính trước khi gửi duyệt.'**
  String get verifyRulesIntro;

  /// No description provided for @verifyRule1.
  ///
  /// In vi, this message translates to:
  /// **'Khách trả 100% khi đặt; tiền được giữ và chuyển cho bạn theo 2 mốc: sau buổi chụp, và sau khi khách đồng ý ảnh + 48 giờ.'**
  String get verifyRule1;

  /// No description provided for @verifyRule2.
  ///
  /// In vi, this message translates to:
  /// **'Bàn giao hai lớp: gửi ảnh mẫu có watermark trước; link ảnh gốc chỉ mở khi khách đồng ý.'**
  String get verifyRule2;

  /// No description provided for @verifyRule3.
  ///
  /// In vi, this message translates to:
  /// **'Khách huỷ trước 48 giờ được hoàn 100%, 24–48 giờ hoàn 50%, dưới 24 giờ không hoàn; bạn huỷ thì khách được hoàn 100%.'**
  String get verifyRule3;

  /// No description provided for @verifyRule4.
  ///
  /// In vi, this message translates to:
  /// **'Thợ cá nhân: nền tảng khấu trừ và nộp thay thuế trên phần chi trả cho bạn.'**
  String get verifyRule4;

  /// No description provided for @verifyRule5.
  ///
  /// In vi, this message translates to:
  /// **'Họ tên, ngày sinh, số định danh được mã hoá; không lưu ảnh selfie; chỉ dùng để xác minh, chống trùng tài khoản và khấu trừ thuế.'**
  String get verifyRule5;

  /// No description provided for @verifyRulesAgree.
  ///
  /// In vi, this message translates to:
  /// **'Tôi đã đọc và đồng ý quy định nhận việc'**
  String get verifyRulesAgree;

  /// No description provided for @verifyPendingHeading.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ duyệt · trong 24 giờ'**
  String get verifyPendingHeading;

  /// No description provided for @verifyPendingSent.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lúc {time} · có kết quả trước {deadline}'**
  String verifyPendingSent(String time, String deadline);

  /// No description provided for @verifyTlFee.
  ///
  /// In vi, this message translates to:
  /// **'Đã trả phí xác minh'**
  String get verifyTlFee;

  /// No description provided for @verifyTlFeeBody.
  ///
  /// In vi, this message translates to:
  /// **'{when} · {amount}'**
  String verifyTlFeeBody(String when, String amount);

  /// No description provided for @verifyTlIdentity.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác minh danh tính'**
  String get verifyTlIdentity;

  /// No description provided for @verifyTlIdentityBody.
  ///
  /// In vi, this message translates to:
  /// **'{method} · {name}'**
  String verifyTlIdentityBody(String method, String name);

  /// No description provided for @verifyMethodVneid.
  ///
  /// In vi, this message translates to:
  /// **'VNeID'**
  String get verifyMethodVneid;

  /// No description provided for @verifyMethodNfc.
  ///
  /// In vi, this message translates to:
  /// **'Chip CCCD'**
  String get verifyMethodNfc;

  /// No description provided for @verifyTlSubmitted.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi duyệt'**
  String get verifyTlSubmitted;

  /// No description provided for @verifyTlSubmittedBody.
  ///
  /// In vi, this message translates to:
  /// **'{when} · đã đồng ý quy định nhận việc'**
  String verifyTlSubmittedBody(String when);

  /// No description provided for @verifyTlReview.
  ///
  /// In vi, this message translates to:
  /// **'Staff duyệt'**
  String get verifyTlReview;

  /// No description provided for @verifyTlReviewBody.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt xong là có tích xanh và nhận đơn'**
  String get verifyTlReviewBody;

  /// No description provided for @verifyPendingNote.
  ///
  /// In vi, this message translates to:
  /// **'Trong lúc chờ, bạn vẫn sửa portfolio, tạo gói và trò chuyện với khách.'**
  String get verifyPendingNote;

  /// No description provided for @verifyViewProfile.
  ///
  /// In vi, this message translates to:
  /// **'Xem hồ sơ'**
  String get verifyViewProfile;

  /// No description provided for @verifyRejectedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ chưa được duyệt'**
  String get verifyRejectedTitle;

  /// No description provided for @verifyRejectedReason.
  ///
  /// In vi, this message translates to:
  /// **'Lý do: {reason}'**
  String verifyRejectedReason(String reason);

  /// No description provided for @verifyReject_fake_avatar.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh đại diện không phải ảnh người thật. Đổi sang ảnh chân dung rõ mặt của bạn rồi gửi lại.'**
  String get verifyReject_fake_avatar;

  /// No description provided for @verifyReject_stolen_portfolio.
  ///
  /// In vi, this message translates to:
  /// **'Portfolio có ảnh không phải của bạn. Gỡ những ảnh đó rồi gửi lại.'**
  String get verifyReject_stolen_portfolio;

  /// No description provided for @verifyReject_identity_mismatch.
  ///
  /// In vi, this message translates to:
  /// **'Danh tính không khớp với tên trên hồ sơ. Xác minh lại danh tính rồi gửi lại.'**
  String get verifyReject_identity_mismatch;

  /// No description provided for @verifyReject_duplicate_account.
  ///
  /// In vi, this message translates to:
  /// **'Danh tính này đã gắn với một tài khoản nhận đơn khác. Liên hệ hỗ trợ nếu đây là nhầm lẫn.'**
  String get verifyReject_duplicate_account;

  /// No description provided for @verifyReject_underage.
  ///
  /// In vi, this message translates to:
  /// **'Bạn cần đủ 18 tuổi để nhận đơn.'**
  String get verifyReject_underage;

  /// No description provided for @verifyFreeResubmitsLeft.
  ///
  /// In vi, this message translates to:
  /// **'Còn {n} lần gửi lại miễn phí'**
  String verifyFreeResubmitsLeft(int n);

  /// No description provided for @verifyNoFreeResubmit.
  ///
  /// In vi, this message translates to:
  /// **'Hết lượt gửi lại miễn phí · gửi lại cần trả phí xác minh mới'**
  String get verifyNoFreeResubmit;

  /// No description provided for @verifyFixAvatar.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh đại diện'**
  String get verifyFixAvatar;

  /// No description provided for @verifyFixAvatarBody.
  ///
  /// In vi, this message translates to:
  /// **'Cần ảnh chân dung thật, rõ mặt'**
  String get verifyFixAvatarBody;

  /// No description provided for @verifyFixPortfolio.
  ///
  /// In vi, this message translates to:
  /// **'Portfolio'**
  String get verifyFixPortfolio;

  /// No description provided for @verifyFixPortfolioBody.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ ảnh không phải của bạn'**
  String get verifyFixPortfolioBody;

  /// No description provided for @verifyFixIdentity.
  ///
  /// In vi, this message translates to:
  /// **'Danh tính'**
  String get verifyFixIdentity;

  /// No description provided for @verifyRejectedNote.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ sửa mục bị từ chối; các bước đã xong được giữ nguyên. Gửi lại thì staff duyệt trong 24 giờ.'**
  String get verifyRejectedNote;

  /// No description provided for @verifyResubmit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa và gửi lại'**
  String get verifyResubmit;

  /// No description provided for @verifyApprovedHeading.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã có thể nhận đơn'**
  String get verifyApprovedHeading;

  /// No description provided for @verifyApprovedBody.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt lúc {when}. Tích xanh đã hiện cạnh tên bạn.'**
  String verifyApprovedBody(String when);

  /// No description provided for @verifyRevokedHeading.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh đã bị thu hồi'**
  String get verifyRevokedHeading;

  /// No description provided for @verifyRevokedBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn tạm thời không nhận đơn. Liên hệ hỗ trợ để biết thêm.'**
  String get verifyRevokedBody;

  /// No description provided for @verifySupportLine.
  ///
  /// In vi, this message translates to:
  /// **'Hỗ trợ: {email}'**
  String verifySupportLine(String email);

  /// No description provided for @verifyIdTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh danh tính'**
  String get verifyIdTitle;

  /// No description provided for @verifyIdHeading.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh bằng căn cước điện tử'**
  String get verifyIdHeading;

  /// No description provided for @verifyIdBody.
  ///
  /// In vi, this message translates to:
  /// **'Không cần gõ hay chụp giấy tờ: mở app VNeID, đồng ý chia sẻ rồi nhập mã PIN VNeID.'**
  String get verifyIdBody;

  /// No description provided for @verifyIdWeOnlyGet.
  ///
  /// In vi, this message translates to:
  /// **'Chúng tôi chỉ nhận'**
  String get verifyIdWeOnlyGet;

  /// No description provided for @verifyIdFieldName.
  ///
  /// In vi, this message translates to:
  /// **'Họ tên'**
  String get verifyIdFieldName;

  /// No description provided for @verifyIdFieldDob.
  ///
  /// In vi, this message translates to:
  /// **'Ngày sinh'**
  String get verifyIdFieldDob;

  /// No description provided for @verifyIdFieldNumber.
  ///
  /// In vi, this message translates to:
  /// **'Số định danh'**
  String get verifyIdFieldNumber;

  /// No description provided for @verifyIdPrivacy.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu ảnh selfie. Dùng để khớp tên tài khoản nhận tiền và chống giả mạo; số định danh được mã hoá.'**
  String get verifyIdPrivacy;

  /// No description provided for @verifyIdConsent.
  ///
  /// In vi, this message translates to:
  /// **'Bấm \"Xác minh bằng VNeID\" là bạn đồng ý chia sẻ ba thông tin trên.'**
  String get verifyIdConsent;

  /// No description provided for @verifyIdNfcLink.
  ///
  /// In vi, this message translates to:
  /// **'Không dùng được VNeID? Quét chip CCCD'**
  String get verifyIdNfcLink;

  /// No description provided for @verifyIdVneid.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh bằng VNeID'**
  String get verifyIdVneid;

  /// No description provided for @verifyNfcTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quét chip CCCD'**
  String get verifyNfcTitle;

  /// No description provided for @verifyNfcStep1.
  ///
  /// In vi, this message translates to:
  /// **'Bước 1/2 · Đọc chip'**
  String get verifyNfcStep1;

  /// No description provided for @verifyNfcStep2.
  ///
  /// In vi, this message translates to:
  /// **'Bước 2/2 · Selfie'**
  String get verifyNfcStep2;

  /// No description provided for @verifyNfcHeading.
  ///
  /// In vi, this message translates to:
  /// **'Áp CCCD vào mặt sau điện thoại'**
  String get verifyNfcHeading;

  /// No description provided for @verifyNfcBody.
  ///
  /// In vi, this message translates to:
  /// **'Giữ yên thẻ ở giữa lưng máy tới khi máy rung. Tháo ốp lưng dày nếu đọc chậm.'**
  String get verifyNfcBody;

  /// No description provided for @verifyNfcNextTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp theo'**
  String get verifyNfcNextTitle;

  /// No description provided for @verifyNfcNextBody.
  ///
  /// In vi, this message translates to:
  /// **'Chụp selfie để kiểm tra người thật'**
  String get verifyNfcNextBody;

  /// No description provided for @verifyNfcNote.
  ///
  /// In vi, this message translates to:
  /// **'Máy cần có NFC. Ảnh selfie chỉ dùng để so với ảnh trong chip, không lưu.'**
  String get verifyNfcNote;

  /// No description provided for @verifyNfcStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu quét'**
  String get verifyNfcStart;

  /// No description provided for @verifySelfieHeading.
  ///
  /// In vi, this message translates to:
  /// **'Chụp selfie 3–5 giây'**
  String get verifySelfieHeading;

  /// No description provided for @verifySelfieBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhìn thẳng vào camera, quay đầu chậm sang trái rồi sang phải.'**
  String get verifySelfieBody;

  /// No description provided for @verifySelfieNote.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh selfie chỉ dùng để so với ảnh trong chip, không lưu.'**
  String get verifySelfieNote;

  /// No description provided for @verifySelfieStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu chụp'**
  String get verifySelfieStart;

  /// No description provided for @verifyIdPassed.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác minh: {name}'**
  String verifyIdPassed(String name);

  /// No description provided for @verifyIdUnderage.
  ///
  /// In vi, this message translates to:
  /// **'Bạn cần đủ 18 tuổi để nhận đơn.'**
  String get verifyIdUnderage;

  /// No description provided for @verifyIdInUse.
  ///
  /// In vi, this message translates to:
  /// **'Danh tính này đã gắn với một tài khoản nhận đơn khác. Liên hệ hỗ trợ nếu đây là nhầm lẫn.'**
  String get verifyIdInUse;

  /// No description provided for @verifyIdRateLimited.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã thử 3 lần hôm nay. Thử lại vào ngày mai.'**
  String get verifyIdRateLimited;

  /// No description provided for @verifyIdFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xác minh được. Thử lại hoặc dùng cách khác.'**
  String get verifyIdFailed;

  /// No description provided for @verifyIdFakeTitle.
  ///
  /// In vi, this message translates to:
  /// **'VNeID (giả lập)'**
  String get verifyIdFakeTitle;

  /// No description provided for @verifyIdFakeBody.
  ///
  /// In vi, this message translates to:
  /// **'Môi trường thử: không mở app VNeID thật. Bấm Đồng ý để nhận một danh tính thử.'**
  String get verifyIdFakeBody;

  /// No description provided for @verifyIdFakeAgree.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý chia sẻ'**
  String get verifyIdFakeAgree;

  /// No description provided for @verifyBizTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh doanh nghiệp'**
  String get verifyBizTitle;

  /// No description provided for @verifyBizIntro.
  ///
  /// In vi, this message translates to:
  /// **'Cần cho con dấu Studio, hơn 3 thành viên và tài khoản nhận tiền đứng tên công ty. Không cần để nhận đơn.'**
  String get verifyBizIntro;

  /// No description provided for @verifyBizTaxCode.
  ///
  /// In vi, this message translates to:
  /// **'Mã số thuế'**
  String get verifyBizTaxCode;

  /// No description provided for @verifyBizLookup.
  ///
  /// In vi, this message translates to:
  /// **'Tra cứu'**
  String get verifyBizLookup;

  /// No description provided for @verifyBizName.
  ///
  /// In vi, this message translates to:
  /// **'Tên'**
  String get verifyBizName;

  /// No description provided for @verifyBizAddress.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ'**
  String get verifyBizAddress;

  /// No description provided for @verifyBizStatus.
  ///
  /// In vi, this message translates to:
  /// **'Tình trạng'**
  String get verifyBizStatus;

  /// No description provided for @verifyBizActive.
  ///
  /// In vi, this message translates to:
  /// **'Đang hoạt động'**
  String get verifyBizActive;

  /// No description provided for @verifyBizInactive.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng hoạt động'**
  String get verifyBizInactive;

  /// No description provided for @verifyBizDocTitle.
  ///
  /// In vi, this message translates to:
  /// **'Người đại diện: cần ảnh giấy đăng ký kinh doanh'**
  String get verifyBizDocTitle;

  /// No description provided for @verifyBizDocBody.
  ///
  /// In vi, this message translates to:
  /// **'Staff đối chiếu người đại diện với chủ studio đã xác minh'**
  String get verifyBizDocBody;

  /// No description provided for @verifyBizHouseholdNote.
  ///
  /// In vi, this message translates to:
  /// **'Hộ kinh doanh: mã số thuế là số định danh của chủ, tự khớp, không cần tải giấy.'**
  String get verifyBizHouseholdNote;

  /// No description provided for @verifyBizSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Gửi duyệt'**
  String get verifyBizSubmit;

  /// No description provided for @verifyBizPending.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ duyệt · trong 24 giờ'**
  String get verifyBizPending;

  /// No description provided for @verifyBizApproved.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác minh doanh nghiệp'**
  String get verifyBizApproved;

  /// No description provided for @verifyBizRejected.
  ///
  /// In vi, this message translates to:
  /// **'Chưa được duyệt: {reason}'**
  String verifyBizRejected(String reason);

  /// No description provided for @verifyBizReject_inactive.
  ///
  /// In vi, this message translates to:
  /// **'Doanh nghiệp không ở tình trạng đang hoạt động.'**
  String get verifyBizReject_inactive;

  /// No description provided for @verifyBizReject_representative_mismatch.
  ///
  /// In vi, this message translates to:
  /// **'Mã số thuế không khớp với danh tính chủ studio.'**
  String get verifyBizReject_representative_mismatch;

  /// No description provided for @verifyBizReject_doc_unreadable.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh giấy đăng ký không đọc được. Chụp lại rõ nét.'**
  String get verifyBizReject_doc_unreadable;

  /// No description provided for @verifyBizNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy mã số thuế này.'**
  String get verifyBizNotFound;

  /// No description provided for @verifyBizNeedsIdentity.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh danh tính chủ studio trước.'**
  String get verifyBizNeedsIdentity;

  /// No description provided for @verifyBizInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Mã số thuế gồm 10 hoặc 12 chữ số.'**
  String get verifyBizInvalid;

  /// No description provided for @settingsVerifyStepsLeft.
  ///
  /// In vi, this message translates to:
  /// **'Còn {n} bước'**
  String settingsVerifyStepsLeft(int n);

  /// No description provided for @settingsVerifyPending.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ duyệt'**
  String get settingsVerifyPending;

  /// No description provided for @settingsVerifyApproved.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác minh'**
  String get settingsVerifyApproved;

  /// No description provided for @settingsVerifyRejected.
  ///
  /// In vi, this message translates to:
  /// **'Chưa được duyệt'**
  String get settingsVerifyRejected;

  /// No description provided for @settingsVerifyRevoked.
  ///
  /// In vi, this message translates to:
  /// **'Đã thu hồi'**
  String get settingsVerifyRevoked;

  /// No description provided for @settingsBusiness.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh doanh nghiệp'**
  String get settingsBusiness;

  /// No description provided for @settingsBusinessTodo.
  ///
  /// In vi, this message translates to:
  /// **'Con dấu Studio, tới 30 thợ'**
  String get settingsBusinessTodo;

  /// No description provided for @profileOwnerStepsLeft.
  ///
  /// In vi, this message translates to:
  /// **'Còn {n} bước để nhận đơn'**
  String profileOwnerStepsLeft(int n);

  /// No description provided for @profileOwnerStepsBody.
  ///
  /// In vi, this message translates to:
  /// **'Khách chưa đặt được bạn cho tới khi xác minh xong.'**
  String get profileOwnerStepsBody;

  /// No description provided for @profileOwnerPending.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ duyệt · trong 24 giờ'**
  String get profileOwnerPending;

  /// No description provided for @profileOwnerPendingBody.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ vẫn hiện \"Chưa nhận đơn\" với khách tới khi được duyệt.'**
  String get profileOwnerPendingBody;

  /// No description provided for @profileOwnerRejected.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ chưa được duyệt'**
  String get profileOwnerRejected;

  /// No description provided for @profileOwnerRejectedBody.
  ///
  /// In vi, this message translates to:
  /// **'Xem lý do và gửi lại.'**
  String get profileOwnerRejectedBody;

  /// No description provided for @profileOwnerContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get profileOwnerContinue;

  /// No description provided for @profileOwnerView.
  ///
  /// In vi, this message translates to:
  /// **'Xem'**
  String get profileOwnerView;

  /// No description provided for @settingsSupportSection.
  ///
  /// In vi, this message translates to:
  /// **'Hỗ trợ'**
  String get settingsSupportSection;

  /// No description provided for @settingsHelp.
  ///
  /// In vi, this message translates to:
  /// **'Trợ giúp'**
  String get settingsHelp;

  /// No description provided for @settingsHelpBody.
  ///
  /// In vi, this message translates to:
  /// **'Câu hỏi thường gặp, liên hệ hỗ trợ'**
  String get settingsHelpBody;

  /// No description provided for @helpTitle.
  ///
  /// In vi, this message translates to:
  /// **'Trợ giúp'**
  String get helpTitle;

  /// No description provided for @helpMyDisputes.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại của bạn'**
  String get helpMyDisputes;

  /// No description provided for @helpDisputeRow.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại #{code} · {name}'**
  String helpDisputeRow(String code, String name);

  /// No description provided for @helpDisputeRowMeta.
  ///
  /// In vi, this message translates to:
  /// **'{status} · {date}'**
  String helpDisputeRowMeta(String status, String date);

  /// No description provided for @helpFaqTitle.
  ///
  /// In vi, this message translates to:
  /// **'Câu hỏi thường gặp'**
  String get helpFaqTitle;

  /// No description provided for @helpContactSupport.
  ///
  /// In vi, this message translates to:
  /// **'Liên hệ hỗ trợ'**
  String get helpContactSupport;

  /// No description provided for @helpEmailLine.
  ///
  /// In vi, this message translates to:
  /// **'Email hỗ trợ: {email}'**
  String helpEmailLine(String email);

  /// No description provided for @supportChatTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hỗ trợ'**
  String get supportChatTitle;

  /// No description provided for @supportChatNote.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ bạn và đội hỗ trợ xem được cuộc trò chuyện này. Đừng gửi mật khẩu hay mã OTP.'**
  String get supportChatNote;

  /// No description provided for @supportChatHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn cho hỗ trợ…'**
  String get supportChatHint;

  /// No description provided for @supportChatEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Bạn cần giúp gì? Nhắn cho đội hỗ trợ, chúng tôi trả lời tại đây và báo cho bạn khi có tin mới.'**
  String get supportChatEmpty;

  /// No description provided for @supportSendFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được tin nhắn. Thử lại.'**
  String get supportSendFailed;

  /// No description provided for @supportRateLimited.
  ///
  /// In vi, this message translates to:
  /// **'Bạn gửi hơi nhanh. Đợi vài phút rồi gửi tiếp.'**
  String get supportRateLimited;

  /// No description provided for @helpTopicPayments.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán'**
  String get helpTopicPayments;

  /// No description provided for @helpTopicCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ & hoàn tiền'**
  String get helpTopicCancel;

  /// No description provided for @helpTopicDelivery.
  ///
  /// In vi, this message translates to:
  /// **'Bàn giao ảnh'**
  String get helpTopicDelivery;

  /// No description provided for @helpTopicDisputes.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại'**
  String get helpTopicDisputes;

  /// No description provided for @helpTopicContact.
  ///
  /// In vi, this message translates to:
  /// **'Liên hệ'**
  String get helpTopicContact;

  /// No description provided for @helpTopicReviews.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá'**
  String get helpTopicReviews;

  /// No description provided for @helpTopicProviders.
  ///
  /// In vi, this message translates to:
  /// **'Dành cho thợ ảnh'**
  String get helpTopicProviders;

  /// No description provided for @helpPayFullQ.
  ///
  /// In vi, this message translates to:
  /// **'Vì sao phải trả trước 100%?'**
  String get helpPayFullQ;

  /// No description provided for @helpPayFullA.
  ///
  /// In vi, this message translates to:
  /// **'Tiền không đến tay thợ ngay. Ứng dụng giữ tiền và chỉ chuyển cho thợ theo 2 đợt: sau buổi chụp, và sau khi bạn đồng ý ảnh rồi kiểm tra bộ ảnh gốc trong 48 giờ. Có lỗi thì bạn được hoàn qua ứng dụng.'**
  String get helpPayFullA;

  /// No description provided for @helpPayHeldQ.
  ///
  /// In vi, this message translates to:
  /// **'Tiền của tôi được giữ ở đâu?'**
  String get helpPayHeldQ;

  /// No description provided for @helpPayHeldA.
  ///
  /// In vi, this message translates to:
  /// **'Tiền do một tổ chức trung gian thanh toán được cấp phép giữ, không nằm trong tài khoản của ứng dụng, và chưa chuyển cho thợ cho tới khi đủ điều kiện.'**
  String get helpPayHeldA;

  /// No description provided for @helpPayQrQ.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển khoản QR sai số tiền thì sao?'**
  String get helpPayQrQ;

  /// No description provided for @helpPayQrA.
  ///
  /// In vi, this message translates to:
  /// **'Hãy chuyển đúng số tiền và nội dung trong 15 phút. Chuyển thiếu, thừa hoặc sau khi QR hết hạn sẽ được hoàn tự động về tài khoản đã chuyển.'**
  String get helpPayQrA;

  /// No description provided for @helpCancelRefundQ.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ buổi chụp được hoàn bao nhiêu?'**
  String get helpCancelRefundQ;

  /// No description provided for @helpCancelRefundA.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ trước giờ chụp từ 48 giờ trở lên: hoàn 100%. Từ 24 đến 48 giờ: hoàn 50%. Dưới 24 giờ: không hoàn. Tính trên toàn bộ số đã trả. Thợ huỷ thì bạn được hoàn 100%.'**
  String get helpCancelRefundA;

  /// No description provided for @helpCancelWhereQ.
  ///
  /// In vi, this message translates to:
  /// **'Tiền hoàn về đâu?'**
  String get helpCancelWhereQ;

  /// No description provided for @helpCancelWhereA.
  ///
  /// In vi, this message translates to:
  /// **'Trả bằng ví MoMo hoặc ZaloPay thì hoàn về ví. Chuyển khoản thì hoàn về tài khoản đã chuyển, hoặc tài khoản khác bạn khai.'**
  String get helpCancelWhereA;

  /// No description provided for @helpCancelLateQ.
  ///
  /// In vi, this message translates to:
  /// **'Thợ giao ảnh trễ thì sao?'**
  String get helpCancelLateQ;

  /// No description provided for @helpCancelLateA.
  ///
  /// In vi, this message translates to:
  /// **'Quá số ngày đã hẹn, bạn được huỷ phần bàn giao và hoàn 100% đợt thanh toán thứ hai; thợ giữ đợt đầu.'**
  String get helpCancelLateA;

  /// No description provided for @helpDeliverySampleQ.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh mẫu có watermark là gì?'**
  String get helpDeliverySampleQ;

  /// No description provided for @helpDeliverySampleA.
  ///
  /// In vi, this message translates to:
  /// **'Thợ gửi ảnh mẫu có watermark trước. Link bộ ảnh gốc bị che và chỉ mở khi bạn bấm \"Đồng ý ảnh\". Không phản hồi trong 3 ngày thì hệ thống tự đồng ý.'**
  String get helpDeliverySampleA;

  /// No description provided for @helpDeliveryEditQ.
  ///
  /// In vi, this message translates to:
  /// **'Muốn sửa ảnh thì làm sao?'**
  String get helpDeliveryEditQ;

  /// No description provided for @helpDeliveryEditA.
  ///
  /// In vi, this message translates to:
  /// **'Trao đổi màu sắc, chỉnh sửa ngay trên ảnh mẫu. Số vòng sửa miễn phí theo gói. Hết lượt thì bạn đồng ý, xin thêm một vòng, hoặc mở khiếu nại.'**
  String get helpDeliveryEditA;

  /// No description provided for @helpDisputeWhenQ.
  ///
  /// In vi, this message translates to:
  /// **'Khi nào tôi mở khiếu nại được?'**
  String get helpDisputeWhenQ;

  /// No description provided for @helpDisputeWhenA.
  ///
  /// In vi, this message translates to:
  /// **'Trong 24 giờ sau khi buổi chụp hoàn thành, hoặc trong 24 giờ sau khi sự kiện có vé trả tiền kết thúc. Với bộ ảnh gốc, bạn có 48 giờ kể từ khi đồng ý ảnh. Quá thời hạn thì nút \"Báo vấn đề\" không còn. Vé không thu phí không có khiếu nại vì không có tiền được giữ.'**
  String get helpDisputeWhenA;

  /// No description provided for @helpDisputeMoneyQ.
  ///
  /// In vi, this message translates to:
  /// **'Trong lúc khiếu nại, tiền ở đâu?'**
  String get helpDisputeMoneyQ;

  /// No description provided for @helpDisputeMoneyA.
  ///
  /// In vi, this message translates to:
  /// **'Tiền tiếp tục được giữ, không chuyển cho thợ. Đội hỗ trợ xem bằng chứng của hai bên rồi quyết định: chuyển cho thợ, hoàn cho bạn, hoặc chia.'**
  String get helpDisputeMoneyA;

  /// No description provided for @helpDisputeEvidenceQ.
  ///
  /// In vi, this message translates to:
  /// **'Ai xem được ảnh bằng chứng?'**
  String get helpDisputeEvidenceQ;

  /// No description provided for @helpDisputeEvidenceA.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ bạn, người bị khiếu nại và đội hỗ trợ.'**
  String get helpDisputeEvidenceA;

  /// No description provided for @helpContactQ.
  ///
  /// In vi, this message translates to:
  /// **'Khi nào tôi gọi được cho thợ?'**
  String get helpContactQ;

  /// No description provided for @helpContactA.
  ///
  /// In vi, this message translates to:
  /// **'Gọi, Zalo, WhatsApp chỉ mở sau khi bạn đã thanh toán. Trước đó bạn nhắn tin hỏi trong ứng dụng. Số điện thoại không hiện công khai.'**
  String get helpContactA;

  /// No description provided for @helpReviewQ.
  ///
  /// In vi, this message translates to:
  /// **'Cà chua và gạch là gì?'**
  String get helpReviewQ;

  /// No description provided for @helpReviewA.
  ///
  /// In vi, this message translates to:
  /// **'Cà chua là hài lòng, gạch là chưa hài lòng; bấm 1 đến 10 lần để nói mức độ. Hồ sơ thợ hiện tỉ lệ cà chua. Mỗi buổi chụp đánh giá một lần, gửi rồi không sửa.'**
  String get helpReviewA;

  /// No description provided for @helpProviderStartQ.
  ///
  /// In vi, this message translates to:
  /// **'Làm sao để bắt đầu nhận đơn?'**
  String get helpProviderStartQ;

  /// No description provided for @helpProviderStartA.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh số điện thoại, đóng phí xác minh (thợ ảnh 99.000₫, studio 299.000₫, không hoàn), xác minh danh tính bằng VNeID hoặc chip CCCD và đồng ý quy định nhận việc. Nhân viên duyệt trong 24 giờ.'**
  String get helpProviderStartA;

  /// No description provided for @helpProviderPaidQ.
  ///
  /// In vi, this message translates to:
  /// **'Khi nào tôi nhận được tiền?'**
  String get helpProviderPaidQ;

  /// No description provided for @helpProviderPaidA.
  ///
  /// In vi, this message translates to:
  /// **'Tiền về theo 2 đợt: sau buổi chụp, và sau khi khách đồng ý ảnh và hết 48 giờ kiểm tra. Chi tự động mỗi ngày vào tài khoản đã xác minh; lần chi đầu do nhân viên duyệt.'**
  String get helpProviderPaidA;

  /// No description provided for @addonKindMakeup.
  ///
  /// In vi, this message translates to:
  /// **'Trang điểm'**
  String get addonKindMakeup;

  /// No description provided for @addonKindRetouch.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh ảnh'**
  String get addonKindRetouch;

  /// No description provided for @addonKindTransport.
  ///
  /// In vi, this message translates to:
  /// **'Đưa đón'**
  String get addonKindTransport;

  /// No description provided for @addonKindOutfit.
  ///
  /// In vi, this message translates to:
  /// **'Trang phục'**
  String get addonKindOutfit;

  /// No description provided for @addonKindOther.
  ///
  /// In vi, this message translates to:
  /// **'Khác'**
  String get addonKindOther;

  /// No description provided for @addonOnce.
  ///
  /// In vi, this message translates to:
  /// **'Một lần'**
  String get addonOnce;

  /// No description provided for @addonUnitPerPerson.
  ///
  /// In vi, this message translates to:
  /// **'Theo người'**
  String get addonUnitPerPerson;

  /// No description provided for @addonUnitPerItem.
  ///
  /// In vi, this message translates to:
  /// **'Theo số lượng'**
  String get addonUnitPerItem;

  /// No description provided for @addonNounPerson.
  ///
  /// In vi, this message translates to:
  /// **'người'**
  String get addonNounPerson;

  /// No description provided for @addonNounPhoto.
  ///
  /// In vi, this message translates to:
  /// **'ảnh'**
  String get addonNounPhoto;

  /// No description provided for @addonNounSet.
  ///
  /// In vi, this message translates to:
  /// **'bộ'**
  String get addonNounSet;

  /// No description provided for @addonNounTime.
  ///
  /// In vi, this message translates to:
  /// **'lần'**
  String get addonNounTime;

  /// No description provided for @addonPriceOnce.
  ///
  /// In vi, this message translates to:
  /// **'{price} · một lần'**
  String addonPriceOnce(String price);

  /// No description provided for @addonPricePer.
  ///
  /// In vi, this message translates to:
  /// **'{price} / {noun}'**
  String addonPricePer(String price, String noun);

  /// No description provided for @addonLineQty.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {qty} {noun}'**
  String addonLineQty(String name, int qty, String noun);

  /// No description provided for @addonSummaryItem.
  ///
  /// In vi, this message translates to:
  /// **'{name} ×{qty}'**
  String addonSummaryItem(String name, int qty);

  /// No description provided for @addonBlockMeta.
  ///
  /// In vi, this message translates to:
  /// **'{qty} {noun} × {price}'**
  String addonBlockMeta(int qty, String noun, String price);

  /// No description provided for @addonsSummary.
  ///
  /// In vi, this message translates to:
  /// **'+ {list}'**
  String addonsSummary(String list);

  /// No description provided for @addonsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ đi kèm'**
  String get addonsTitle;

  /// No description provided for @addonsActiveCount.
  ///
  /// In vi, this message translates to:
  /// **'{n}/10 dịch vụ đang bật'**
  String addonsActiveCount(int n);

  /// No description provided for @addonsAppliesAll.
  ///
  /// In vi, this message translates to:
  /// **'Áp dụng: mọi gói'**
  String get addonsAppliesAll;

  /// No description provided for @addonsAppliesTo.
  ///
  /// In vi, this message translates to:
  /// **'Áp dụng: {names}'**
  String addonsAppliesTo(String names);

  /// No description provided for @addonsToggle.
  ///
  /// In vi, this message translates to:
  /// **'Bật {name}'**
  String addonsToggle(String name);

  /// No description provided for @addonsAdd.
  ///
  /// In vi, this message translates to:
  /// **'Thêm dịch vụ'**
  String get addonsAdd;

  /// No description provided for @addonsEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có dịch vụ đi kèm'**
  String get addonsEmptyTitle;

  /// No description provided for @addonsEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Thêm trang điểm, chỉnh ảnh hay xe đưa đón để khách chọn khi đặt lịch.'**
  String get addonsEmptyBody;

  /// No description provided for @addonsLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được dịch vụ đi kèm. Thử lại.'**
  String get addonsLoadError;

  /// No description provided for @addonsLimitReached.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã bật đủ 10 dịch vụ. Tắt bớt một dịch vụ để bật dịch vụ này.'**
  String get addonsLimitReached;

  /// No description provided for @addonsSaveFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được. Thử lại'**
  String get addonsSaveFailed;

  /// No description provided for @addonEditAddTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thêm dịch vụ đi kèm'**
  String get addonEditAddTitle;

  /// No description provided for @addonEditEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sửa dịch vụ đi kèm'**
  String get addonEditEditTitle;

  /// No description provided for @addonEditClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get addonEditClose;

  /// No description provided for @addonFieldKind.
  ///
  /// In vi, this message translates to:
  /// **'Loại'**
  String get addonFieldKind;

  /// No description provided for @addonFieldName.
  ///
  /// In vi, this message translates to:
  /// **'Tên dịch vụ'**
  String get addonFieldName;

  /// No description provided for @addonFieldDescription.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả · không bắt buộc'**
  String get addonFieldDescription;

  /// No description provided for @addonFieldUnit.
  ///
  /// In vi, this message translates to:
  /// **'Cách tính'**
  String get addonFieldUnit;

  /// No description provided for @addonFieldPriceOnce.
  ///
  /// In vi, this message translates to:
  /// **'Giá (₫)'**
  String get addonFieldPriceOnce;

  /// No description provided for @addonFieldPricePer.
  ///
  /// In vi, this message translates to:
  /// **'Giá / {noun} (₫)'**
  String addonFieldPricePer(String noun);

  /// No description provided for @addonFieldMax.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa'**
  String get addonFieldMax;

  /// No description provided for @addonFieldApplies.
  ///
  /// In vi, this message translates to:
  /// **'Áp dụng cho'**
  String get addonFieldApplies;

  /// No description provided for @addonAppliesAllChip.
  ///
  /// In vi, this message translates to:
  /// **'Mọi gói'**
  String get addonAppliesAllChip;

  /// No description provided for @addonAppliesPickChip.
  ///
  /// In vi, this message translates to:
  /// **'Chọn gói'**
  String get addonAppliesPickChip;

  /// No description provided for @addonPickPackagesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn gói áp dụng'**
  String get addonPickPackagesTitle;

  /// No description provided for @addonPickPackagesDone.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get addonPickPackagesDone;

  /// No description provided for @addonResponsibility.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chịu trách nhiệm với khách về dịch vụ này, kể cả khi thuê người ngoài.'**
  String get addonResponsibility;

  /// No description provided for @addonSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get addonSave;

  /// No description provided for @addonDelete.
  ///
  /// In vi, this message translates to:
  /// **'Xoá dịch vụ'**
  String get addonDelete;

  /// No description provided for @addonDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xoá dịch vụ này?'**
  String get addonDeleteTitle;

  /// No description provided for @addonDeleteBody.
  ///
  /// In vi, this message translates to:
  /// **'Booking đã đặt vẫn giữ dịch vụ này.'**
  String get addonDeleteBody;

  /// No description provided for @addonDeleteConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xoá'**
  String get addonDeleteConfirm;

  /// No description provided for @addonDeleteKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get addonDeleteKeep;

  /// No description provided for @addonSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu dịch vụ'**
  String get addonSaved;

  /// No description provided for @addonDeleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã xoá dịch vụ'**
  String get addonDeleted;

  /// No description provided for @addonErrName.
  ///
  /// In vi, this message translates to:
  /// **'Tên 2–60 ký tự'**
  String get addonErrName;

  /// No description provided for @addonErrDescription.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả tối đa 200 ký tự'**
  String get addonErrDescription;

  /// No description provided for @addonErrPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá từ 10.000₫ tới 50.000.000₫'**
  String get addonErrPrice;

  /// No description provided for @addonErrMaxQty.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa từ 1 tới 10'**
  String get addonErrMaxQty;

  /// No description provided for @addonErrContact.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ số điện thoại, Zalo hoặc link ra khỏi nội dung'**
  String get addonErrContact;

  /// No description provided for @addonErrPackages.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ít nhất một gói'**
  String get addonErrPackages;

  /// No description provided for @settingsAddons.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ đi kèm'**
  String get settingsAddons;

  /// No description provided for @profileEditAddons.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ đi kèm'**
  String get profileEditAddons;

  /// No description provided for @setupAddAddon.
  ///
  /// In vi, this message translates to:
  /// **'Thêm dịch vụ đi kèm'**
  String get setupAddAddon;

  /// No description provided for @bookAddonsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thêm dịch vụ'**
  String get bookAddonsTitle;

  /// No description provided for @bookAddonsOptional.
  ///
  /// In vi, this message translates to:
  /// **'Không bắt buộc'**
  String get bookAddonsOptional;

  /// No description provided for @bookAddonLess.
  ///
  /// In vi, this message translates to:
  /// **'Bớt một {unit}'**
  String bookAddonLess(String unit);

  /// No description provided for @bookAddonMore.
  ///
  /// In vi, this message translates to:
  /// **'Thêm một {unit}'**
  String bookAddonMore(String unit);

  /// No description provided for @bookAddonQty.
  ///
  /// In vi, this message translates to:
  /// **'{name}: {qty} {unit}'**
  String bookAddonQty(String name, int qty, String unit);

  /// No description provided for @bookAddonDropped.
  ///
  /// In vi, this message translates to:
  /// **'Đã bỏ {names} vì không áp dụng cho gói này'**
  String bookAddonDropped(String names);

  /// No description provided for @bookAddonsChanged.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ đi kèm vừa thay đổi, kiểm tra lại trước khi thanh toán'**
  String get bookAddonsChanged;

  /// No description provided for @bookPickupTitle.
  ///
  /// In vi, this message translates to:
  /// **'Điểm đón'**
  String get bookPickupTitle;

  /// No description provided for @bookPickupHint.
  ///
  /// In vi, this message translates to:
  /// **'Tên điểm đón (tối thiểu 3 ký tự)'**
  String get bookPickupHint;

  /// No description provided for @bookPickupPrivate.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ thợ chụp cho bạn thấy điểm đón.'**
  String get bookPickupPrivate;

  /// No description provided for @bookPickupRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập điểm đón cho xe đưa đón'**
  String get bookPickupRequired;

  /// No description provided for @bookPickupLine.
  ///
  /// In vi, this message translates to:
  /// **'Điểm đón: {name}'**
  String bookPickupLine(String name);

  /// No description provided for @safetyMore.
  ///
  /// In vi, this message translates to:
  /// **'Thêm tuỳ chọn'**
  String get safetyMore;

  /// No description provided for @safetyShareProfile.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ hồ sơ'**
  String get safetyShareProfile;

  /// No description provided for @safetyLinkCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép liên kết hồ sơ'**
  String get safetyLinkCopied;

  /// No description provided for @safetyReport.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo'**
  String get safetyReport;

  /// No description provided for @safetyReportPost.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo bài viết'**
  String get safetyReportPost;

  /// No description provided for @safetyReportMessage.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo tin nhắn'**
  String get safetyReportMessage;

  /// No description provided for @safetyReportEvent.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo sự kiện'**
  String get safetyReportEvent;

  /// No description provided for @safetyReportUser.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo {name}'**
  String safetyReportUser(String name);

  /// No description provided for @safetyBlock.
  ///
  /// In vi, this message translates to:
  /// **'Chặn {name}'**
  String safetyBlock(String name);

  /// No description provided for @safetyUnblock.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ chặn {name}'**
  String safetyUnblock(String name);

  /// No description provided for @reportTitleUser.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo {name}'**
  String reportTitleUser(String name);

  /// No description provided for @reportTitlePost.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo bài viết'**
  String get reportTitlePost;

  /// No description provided for @reportTitleMessage.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo tin nhắn'**
  String get reportTitleMessage;

  /// No description provided for @reportTitleEvent.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo sự kiện'**
  String get reportTitleEvent;

  /// No description provided for @reportAnonymous.
  ///
  /// In vi, this message translates to:
  /// **'Người bị báo cáo không biết ai đã báo cáo.'**
  String get reportAnonymous;

  /// No description provided for @reportReasonTitle.
  ///
  /// In vi, this message translates to:
  /// **'Vì sao bạn báo cáo?'**
  String get reportReasonTitle;

  /// No description provided for @reportReasonSpam.
  ///
  /// In vi, this message translates to:
  /// **'Spam hoặc quảng cáo'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonScam.
  ///
  /// In vi, this message translates to:
  /// **'Lừa đảo, đòi chuyển tiền ngoài ứng dụng'**
  String get reportReasonScam;

  /// No description provided for @reportReasonHarassment.
  ///
  /// In vi, this message translates to:
  /// **'Quấy rối hoặc xúc phạm'**
  String get reportReasonHarassment;

  /// No description provided for @reportReasonInappropriate.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung nhạy cảm, không phù hợp'**
  String get reportReasonInappropriate;

  /// No description provided for @reportReasonStolen.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh lấy cắp, vi phạm bản quyền'**
  String get reportReasonStolen;

  /// No description provided for @reportReasonImpersonation.
  ///
  /// In vi, this message translates to:
  /// **'Giả mạo người khác'**
  String get reportReasonImpersonation;

  /// No description provided for @reportReasonOther.
  ///
  /// In vi, this message translates to:
  /// **'Lý do khác'**
  String get reportReasonOther;

  /// No description provided for @reportTextLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả thêm (tuỳ chọn)'**
  String get reportTextLabel;

  /// No description provided for @reportTextRequired.
  ///
  /// In vi, this message translates to:
  /// **'Lý do khác cần mô tả ít nhất 10 ký tự'**
  String get reportTextRequired;

  /// No description provided for @reportBlockAlso.
  ///
  /// In vi, this message translates to:
  /// **'Chặn {name}'**
  String reportBlockAlso(String name);

  /// No description provided for @reportBlockAlsoBody.
  ///
  /// In vi, this message translates to:
  /// **'Hai bên không thấy bài của nhau, không nhắn tin hay đặt lịch với nhau.'**
  String get reportBlockAlsoBody;

  /// No description provided for @reportSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Gửi báo cáo'**
  String get reportSubmit;

  /// No description provided for @reportSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi báo cáo. Cảm ơn bạn.'**
  String get reportSent;

  /// No description provided for @reportSentBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi báo cáo và chặn {name}.'**
  String reportSentBlocked(String name);

  /// No description provided for @reportDuplicate.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã báo cáo nội dung này rồi.'**
  String get reportDuplicate;

  /// No description provided for @reportLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã gửi nhiều báo cáo hôm nay. Thử lại ngày mai.'**
  String get reportLimit;

  /// No description provided for @reportFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được. Thử lại.'**
  String get reportFailed;

  /// No description provided for @blockConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chặn {name}?'**
  String blockConfirmTitle(String name);

  /// No description provided for @blockConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Hai bên sẽ không thấy bài của nhau, không nhắn tin hay đặt lịch với nhau. Buổi chụp đã đặt vẫn giữ; cần trao đổi thì liên hệ hỗ trợ. {name} không nhận thông báo.'**
  String blockConfirmBody(String name);

  /// No description provided for @blockConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Chặn'**
  String get blockConfirm;

  /// No description provided for @blockKeep.
  ///
  /// In vi, this message translates to:
  /// **'Không chặn'**
  String get blockKeep;

  /// No description provided for @blockDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã chặn {name}'**
  String blockDone(String name);

  /// No description provided for @blockFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa chặn được. Thử lại.'**
  String get blockFailed;

  /// No description provided for @blockLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã chặn quá nhiều người. Bỏ chặn bớt rồi thử lại.'**
  String get blockLimit;

  /// No description provided for @unblockConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ chặn {name}?'**
  String unblockConfirmTitle(String name);

  /// No description provided for @unblockConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Hai bên lại thấy bài của nhau, nhắn tin và đặt lịch được.'**
  String get unblockConfirmBody;

  /// No description provided for @unblockConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ chặn'**
  String get unblockConfirm;

  /// No description provided for @unblockKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ chặn'**
  String get unblockKeep;

  /// No description provided for @unblockDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã bỏ chặn {name}'**
  String unblockDone(String name);

  /// No description provided for @blockedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Người đã chặn'**
  String get blockedTitle;

  /// No description provided for @blockedNote.
  ///
  /// In vi, this message translates to:
  /// **'Người bạn chặn không thấy bài của bạn, không nhắn tin hay đặt lịch với bạn. Họ không nhận thông báo.'**
  String get blockedNote;

  /// No description provided for @blockedSince.
  ///
  /// In vi, this message translates to:
  /// **'Chặn {date}'**
  String blockedSince(String date);

  /// No description provided for @blockedUnblock.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ chặn'**
  String get blockedUnblock;

  /// No description provided for @blockedEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa chặn ai'**
  String get blockedEmptyTitle;

  /// No description provided for @blockedEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Chặn từ menu … trên hồ sơ, bài viết hoặc tin nhắn.'**
  String get blockedEmptyBody;

  /// No description provided for @settingsBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Người đã chặn'**
  String get settingsBlocked;

  /// No description provided for @settingsBlockedBody.
  ///
  /// In vi, this message translates to:
  /// **'Xem và bỏ chặn'**
  String get settingsBlockedBody;

  /// No description provided for @profileBlockedByMeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã chặn {name}'**
  String profileBlockedByMeTitle(String name);

  /// No description provided for @profileBlockedByMeBody.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ chặn để xem hồ sơ, nhắn tin và đặt lịch.'**
  String get profileBlockedByMeBody;

  /// No description provided for @profileBlockedByThemTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không xem được hồ sơ này'**
  String get profileBlockedByThemTitle;

  /// No description provided for @profileBlockedByThemBody.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ này không hiển thị với bạn.'**
  String get profileBlockedByThemBody;

  /// No description provided for @postHiddenTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không xem được bài này'**
  String get postHiddenTitle;

  /// No description provided for @postHiddenBody.
  ///
  /// In vi, this message translates to:
  /// **'Bài này không hiển thị với bạn.'**
  String get postHiddenBody;

  /// No description provided for @chatBlockedByMe.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã chặn {name}. Bỏ chặn để nhắn tin.'**
  String chatBlockedByMe(String name);

  /// No description provided for @chatBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Không gửi được tin nhắn trong cuộc trò chuyện này.'**
  String get chatBlocked;

  /// No description provided for @chatMessageRemoved.
  ///
  /// In vi, this message translates to:
  /// **'Tin nhắn đã bị gỡ'**
  String get chatMessageRemoved;

  /// No description provided for @bookingBlockedNote.
  ///
  /// In vi, this message translates to:
  /// **'Hai bên đã chặn nhau. Cần trao đổi về buổi chụp, hãy liên hệ hỗ trợ.'**
  String get bookingBlockedNote;

  /// No description provided for @eventErrBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không đăng ký được sự kiện này.'**
  String get eventErrBlocked;

  /// No description provided for @chatErrBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Không gửi được: hai bên đã chặn nhau.'**
  String get chatErrBlocked;

  /// No description provided for @deliverySubmitTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nộp bàn giao · vòng {round}'**
  String deliverySubmitTitle(int round);

  /// No description provided for @deliverySamplesHint.
  ///
  /// In vi, this message translates to:
  /// **'3–20 ảnh mẫu · tự đóng watermark khi tải lên'**
  String get deliverySamplesHint;

  /// No description provided for @deliveryAddSample.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh mẫu'**
  String get deliveryAddSample;

  /// No description provided for @deliverySampleProcessing.
  ///
  /// In vi, this message translates to:
  /// **'Đang đóng watermark...'**
  String get deliverySampleProcessing;

  /// No description provided for @deliverySampleFailed.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi'**
  String get deliverySampleFailed;

  /// No description provided for @deliverySampleRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get deliverySampleRetry;

  /// No description provided for @deliverySampleRemove.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ảnh này'**
  String get deliverySampleRemove;

  /// No description provided for @deliveryLinkLabel.
  ///
  /// In vi, this message translates to:
  /// **'Link bộ ảnh gốc'**
  String get deliveryLinkLabel;

  /// No description provided for @deliveryLinkInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Dán link http(s) hợp lệ'**
  String get deliveryLinkInvalid;

  /// No description provided for @deliveryCountLabel.
  ///
  /// In vi, this message translates to:
  /// **'Số ảnh gốc'**
  String get deliveryCountLabel;

  /// No description provided for @deliveryCountInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số ảnh gốc'**
  String get deliveryCountInvalid;

  /// No description provided for @deliveryNoteLabel.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú · tuỳ chọn'**
  String get deliveryNoteLabel;

  /// No description provided for @deliveryLockNote.
  ///
  /// In vi, this message translates to:
  /// **'Khách chỉ thấy link sau khi đồng ý ảnh mẫu'**
  String get deliveryLockNote;

  /// No description provided for @deliverySubmit.
  ///
  /// In vi, this message translates to:
  /// **'Nộp bàn giao'**
  String get deliverySubmit;

  /// No description provided for @deliveryNeedSamples.
  ///
  /// In vi, this message translates to:
  /// **'Cần ít nhất 3 ảnh mẫu'**
  String get deliveryNeedSamples;

  /// No description provided for @deliveryTooManySamples.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 20 ảnh mẫu'**
  String get deliveryTooManySamples;

  /// No description provided for @deliveryWaitProcessing.
  ///
  /// In vi, this message translates to:
  /// **'Đợi ảnh mẫu đóng watermark xong'**
  String get deliveryWaitProcessing;

  /// No description provided for @deliveryCustomerNotes.
  ///
  /// In vi, this message translates to:
  /// **'Khách muốn chỉnh sửa'**
  String get deliveryCustomerNotes;

  /// No description provided for @deliveryCustomerNotesRound.
  ///
  /// In vi, this message translates to:
  /// **'Khách muốn chỉnh sửa vòng {round}'**
  String deliveryCustomerNotesRound(int round);

  /// No description provided for @deliveryPhotoNoteCaption.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh {index}: {note}'**
  String deliveryPhotoNoteCaption(int index, String note);

  /// No description provided for @deliverySubmitted.
  ///
  /// In vi, this message translates to:
  /// **'Đã nộp vòng {round}'**
  String deliverySubmitted(int round);

  /// No description provided for @deliveryNotReady.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh mẫu đang xử lý, đợi một chút rồi nộp lại.'**
  String get deliveryNotReady;

  /// No description provided for @deliveryReviewTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bàn giao · vòng {round}'**
  String deliveryReviewTitle(int round);

  /// No description provided for @deliveryReviewApprovedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bàn giao · đã đồng ý'**
  String get deliveryReviewApprovedTitle;

  /// No description provided for @deliveryWaitingApprovalBadge.
  ///
  /// In vi, this message translates to:
  /// **'Chờ bạn duyệt'**
  String get deliveryWaitingApprovalBadge;

  /// No description provided for @deliverySenderInfo.
  ///
  /// In vi, this message translates to:
  /// **'{name} gửi {count} ảnh mẫu · {date}'**
  String deliverySenderInfo(String name, int count, String date);

  /// No description provided for @deliveryOriginalsCardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bộ ảnh gốc · {count} ảnh'**
  String deliveryOriginalsCardTitle(int count);

  /// No description provided for @deliveryOriginalsLocked.
  ///
  /// In vi, this message translates to:
  /// **'Mở khi bạn đồng ý ảnh'**
  String get deliveryOriginalsLocked;

  /// No description provided for @deliveryOriginalsOpen.
  ///
  /// In vi, this message translates to:
  /// **'Mở bộ ảnh gốc'**
  String get deliveryOriginalsOpen;

  /// No description provided for @deliveryOriginalsSubApproved.
  ///
  /// In vi, this message translates to:
  /// **'{name} gửi {date}'**
  String deliveryOriginalsSubApproved(String name, String date);

  /// No description provided for @deliveryRevisionsLeft.
  ///
  /// In vi, this message translates to:
  /// **'Còn {used}/{total} lượt sửa miễn phí'**
  String deliveryRevisionsLeft(int used, int total);

  /// No description provided for @deliveryRevisionsExhausted.
  ///
  /// In vi, this message translates to:
  /// **'Hết lượt sửa miễn phí ({total}/{total})'**
  String deliveryRevisionsExhausted(int total);

  /// No description provided for @deliveryAutoApproveHint.
  ///
  /// In vi, this message translates to:
  /// **'Tự đồng ý sau {time} nếu bạn không phản hồi'**
  String deliveryAutoApproveHint(String time);

  /// No description provided for @deliveryRequestRevision.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu chỉnh sửa'**
  String get deliveryRequestRevision;

  /// No description provided for @deliveryApprove.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý ảnh'**
  String get deliveryApprove;

  /// No description provided for @deliveryAskExtraRound.
  ///
  /// In vi, this message translates to:
  /// **'Xin thêm 1 vòng'**
  String get deliveryAskExtraRound;

  /// No description provided for @deliveryExtraRoundPending.
  ///
  /// In vi, this message translates to:
  /// **'Đã xin thêm 1 vòng · chờ {name} trả lời'**
  String deliveryExtraRoundPending(String name);

  /// No description provided for @deliveryApproveConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý ảnh?'**
  String get deliveryApproveConfirmTitle;

  /// No description provided for @deliveryApproveConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý thì link ảnh gốc mở ra; bạn có 48 giờ để kiểm tra.'**
  String get deliveryApproveConfirmBody;

  /// No description provided for @deliveryApproveConfirmReview.
  ///
  /// In vi, this message translates to:
  /// **'Xem lại'**
  String get deliveryApproveConfirmReview;

  /// No description provided for @deliveryApprovedToast.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã đồng ý ảnh lúc {time}. Link bộ ảnh gốc đã mở.'**
  String deliveryApprovedToast(String time);

  /// No description provided for @deliveryCheckCardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra bộ ảnh gốc trong 48 giờ'**
  String get deliveryCheckCardTitle;

  /// No description provided for @deliveryCheckCardHoursLeft.
  ///
  /// In vi, this message translates to:
  /// **'còn {hours} giờ'**
  String deliveryCheckCardHoursLeft(int hours);

  /// No description provided for @deliveryCheckCardHint.
  ///
  /// In vi, this message translates to:
  /// **'Tải và kiểm tra chất lượng file gốc. Sau 48 giờ hệ thống tự động hoàn tất đơn.'**
  String get deliveryCheckCardHint;

  /// No description provided for @deliveryCheckExpired.
  ///
  /// In vi, this message translates to:
  /// **'Đã hết thời gian kiểm tra'**
  String get deliveryCheckExpired;

  /// No description provided for @deliveryReportOriginals.
  ///
  /// In vi, this message translates to:
  /// **'Báo vấn đề với ảnh gốc'**
  String get deliveryReportOriginals;

  /// No description provided for @deliveryRateShoot.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá buổi chụp'**
  String get deliveryRateShoot;

  /// No description provided for @deliveryViewReview.
  ///
  /// In vi, this message translates to:
  /// **'Xem đánh giá'**
  String get deliveryViewReview;

  /// No description provided for @deliverySamplesPurged.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh mẫu đã xoá sau 90 ngày'**
  String get deliverySamplesPurged;

  /// No description provided for @deliveryNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy bàn giao'**
  String get deliveryNotFound;

  /// No description provided for @deliveryRevisionSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu chỉnh sửa'**
  String get deliveryRevisionSheetTitle;

  /// No description provided for @deliveryRevisionSheetSelectedCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} ảnh'**
  String deliveryRevisionSheetSelectedCount(int count);

  /// No description provided for @deliveryRevisionSheetHint.
  ///
  /// In vi, this message translates to:
  /// **'Chạm ảnh để sửa ghi chú riêng của ảnh đó.'**
  String get deliveryRevisionSheetHint;

  /// No description provided for @deliveryRevisionGeneralNote.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú chung'**
  String get deliveryRevisionGeneralNote;

  /// No description provided for @deliveryRevisionRoundFree.
  ///
  /// In vi, this message translates to:
  /// **'Vòng sửa {round}/{total} (miễn phí)'**
  String deliveryRevisionRoundFree(int round, int total);

  /// No description provided for @deliveryRevisionSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi yêu cầu'**
  String get deliveryRevisionSend;

  /// No description provided for @deliveryRevisionSendDisabled.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ảnh hoặc ghi chú điều cần sửa'**
  String get deliveryRevisionSendDisabled;

  /// No description provided for @deliveryRevisionNoteForPhoto.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú cho ảnh {index}'**
  String deliveryRevisionNoteForPhoto(int index);

  /// No description provided for @deliveryRevisionChipBrighter.
  ///
  /// In vi, this message translates to:
  /// **'Da sáng hơn'**
  String get deliveryRevisionChipBrighter;

  /// No description provided for @deliveryRevisionChipLessYellow.
  ///
  /// In vi, this message translates to:
  /// **'Bớt vàng'**
  String get deliveryRevisionChipLessYellow;

  /// No description provided for @deliveryRevisionChipRemoveObject.
  ///
  /// In vi, this message translates to:
  /// **'Xoá vật thể'**
  String get deliveryRevisionChipRemoveObject;

  /// No description provided for @deliveryRevisionChipStraighten.
  ///
  /// In vi, this message translates to:
  /// **'Cân lại nghiêng'**
  String get deliveryRevisionChipStraighten;

  /// No description provided for @deliveryExtraRoundTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xin thêm 1 vòng'**
  String get deliveryExtraRoundTitle;

  /// No description provided for @deliveryExtraRoundHint.
  ///
  /// In vi, this message translates to:
  /// **'Hết lượt sửa miễn phí. {name} có thể cho thêm hoặc không.'**
  String deliveryExtraRoundHint(String name);

  /// No description provided for @deliveryExtraRoundSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi đề nghị'**
  String get deliveryExtraRoundSend;

  /// No description provided for @disputeErrNotEligible.
  ///
  /// In vi, this message translates to:
  /// **'Khoản này không còn mở khiếu nại được.'**
  String get disputeErrNotEligible;

  /// No description provided for @disputeErrDeadline.
  ///
  /// In vi, this message translates to:
  /// **'Đã quá thời hạn báo vấn đề.'**
  String get disputeErrDeadline;

  /// No description provided for @disputeErrConflict.
  ///
  /// In vi, this message translates to:
  /// **'Đã có một khiếu nại đang mở cho khoản này.'**
  String get disputeErrConflict;

  /// No description provided for @disputeErrGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được. Kiểm tra kết nối rồi thử lại.'**
  String get disputeErrGeneric;

  /// No description provided for @disputeSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Báo vấn đề'**
  String get disputeSheetTitle;

  /// No description provided for @disputeSheetTitleDelivery.
  ///
  /// In vi, this message translates to:
  /// **'Báo vấn đề với ảnh gốc'**
  String get disputeSheetTitleDelivery;

  /// No description provided for @disputeWindowLeft.
  ///
  /// In vi, this message translates to:
  /// **'Còn {hours} giờ để báo vấn đề. Tiền của buổi chụp được giữ tới khi có kết quả.'**
  String disputeWindowLeft(int hours);

  /// No description provided for @disputeWindowLeftTicket.
  ///
  /// In vi, this message translates to:
  /// **'Còn {hours} giờ để báo vấn đề. Tiền vé được giữ tới khi có kết quả.'**
  String disputeWindowLeftTicket(int hours);

  /// No description provided for @disputeWindowLeftDelivery.
  ///
  /// In vi, this message translates to:
  /// **'Còn {hours} giờ để kiểm tra bộ ảnh gốc. Đợt thanh toán thứ hai được giữ tới khi có kết quả.'**
  String disputeWindowLeftDelivery(int hours);

  /// No description provided for @disputeReasonTitle.
  ///
  /// In vi, this message translates to:
  /// **'Vấn đề là gì?'**
  String get disputeReasonTitle;

  /// No description provided for @disputeReasonNoShow.
  ///
  /// In vi, this message translates to:
  /// **'Thợ không đến'**
  String get disputeReasonNoShow;

  /// No description provided for @disputeReasonNotAsAgreed.
  ///
  /// In vi, this message translates to:
  /// **'Không đúng thoả thuận'**
  String get disputeReasonNotAsAgreed;

  /// No description provided for @disputeReasonPhotosMissing.
  ///
  /// In vi, this message translates to:
  /// **'Thiếu ảnh'**
  String get disputeReasonPhotosMissing;

  /// No description provided for @disputeReasonNotAsSample.
  ///
  /// In vi, this message translates to:
  /// **'Khác ảnh mẫu'**
  String get disputeReasonNotAsSample;

  /// No description provided for @disputeReasonLinkBroken.
  ///
  /// In vi, this message translates to:
  /// **'Link hỏng'**
  String get disputeReasonLinkBroken;

  /// No description provided for @disputeReasonEventNotHeld.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện không diễn ra'**
  String get disputeReasonEventNotHeld;

  /// No description provided for @disputeReasonNotAsDescribed.
  ///
  /// In vi, this message translates to:
  /// **'Khác mô tả'**
  String get disputeReasonNotAsDescribed;

  /// No description provided for @disputeReasonOther.
  ///
  /// In vi, this message translates to:
  /// **'Lý do khác'**
  String get disputeReasonOther;

  /// No description provided for @disputeDescriptionLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả'**
  String get disputeDescriptionLabel;

  /// No description provided for @disputeDescriptionHint.
  ///
  /// In vi, this message translates to:
  /// **'Chuyện gì đã xảy ra? Càng cụ thể, hỗ trợ xử lý càng nhanh.'**
  String get disputeDescriptionHint;

  /// No description provided for @disputeDescriptionTooShort.
  ///
  /// In vi, this message translates to:
  /// **'Viết ít nhất 10 ký tự'**
  String get disputeDescriptionTooShort;

  /// No description provided for @disputeEvidenceTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh bằng chứng · {count}/5'**
  String disputeEvidenceTitle(int count);

  /// No description provided for @disputeEvidenceAdd.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh'**
  String get disputeEvidenceAdd;

  /// No description provided for @disputeEvidenceRemove.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ảnh'**
  String get disputeEvidenceRemove;

  /// No description provided for @disputeEvidenceNote.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh chỉ bạn, người bị khiếu nại và đội hỗ trợ xem được.'**
  String get disputeEvidenceNote;

  /// No description provided for @disputeEvidenceFailed.
  ///
  /// In vi, this message translates to:
  /// **'Một ảnh chưa tải lên được. Chạm để thử lại.'**
  String get disputeEvidenceFailed;

  /// No description provided for @disputeSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Gửi khiếu nại'**
  String get disputeSubmit;

  /// No description provided for @disputeSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi khiếu nại. Tiền được giữ tới khi có kết quả.'**
  String get disputeSent;

  /// No description provided for @disputeDiscardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ nội dung đang viết?'**
  String get disputeDiscardTitle;

  /// No description provided for @disputeDiscardConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ'**
  String get disputeDiscardConfirm;

  /// No description provided for @disputeDiscardKeep.
  ///
  /// In vi, this message translates to:
  /// **'Viết tiếp'**
  String get disputeDiscardKeep;

  /// No description provided for @disputeSheetClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get disputeSheetClose;

  /// No description provided for @disputeReportProblem.
  ///
  /// In vi, this message translates to:
  /// **'Báo vấn đề · còn {hours} giờ'**
  String disputeReportProblem(int hours);

  /// No description provided for @ticketReportProblem.
  ///
  /// In vi, this message translates to:
  /// **'Báo vấn đề'**
  String get ticketReportProblem;

  /// No description provided for @disputeBannerOpen.
  ///
  /// In vi, this message translates to:
  /// **'Đang khiếu nại'**
  String get disputeBannerOpen;

  /// No description provided for @disputeBannerOpenBody.
  ///
  /// In vi, this message translates to:
  /// **'Tiền được giữ tới khi có kết quả.'**
  String get disputeBannerOpenBody;

  /// No description provided for @disputeBannerResolved.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại đã có kết quả'**
  String get disputeBannerResolved;

  /// No description provided for @disputeBannerView.
  ///
  /// In vi, this message translates to:
  /// **'Xem khiếu nại'**
  String get disputeBannerView;

  /// No description provided for @disputeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại #{code}'**
  String disputeTitle(String code);

  /// No description provided for @disputeStatusOpen.
  ///
  /// In vi, this message translates to:
  /// **'Đang xem xét'**
  String get disputeStatusOpen;

  /// No description provided for @disputeStatusResolved.
  ///
  /// In vi, this message translates to:
  /// **'Đã xử lý'**
  String get disputeStatusResolved;

  /// No description provided for @disputeHeld.
  ///
  /// In vi, this message translates to:
  /// **'Tiền đang giữ'**
  String get disputeHeld;

  /// No description provided for @disputeHeldNote.
  ///
  /// In vi, this message translates to:
  /// **'Tạm dừng chuyển cho tới khi có kết quả'**
  String get disputeHeldNote;

  /// No description provided for @disputeOpenedAt.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lúc'**
  String get disputeOpenedAt;

  /// No description provided for @disputeStepSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi khiếu nại'**
  String get disputeStepSent;

  /// No description provided for @disputeStepSentBody.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả và {count} ảnh bằng chứng'**
  String disputeStepSentBody(int count);

  /// No description provided for @disputeStepReview.
  ///
  /// In vi, this message translates to:
  /// **'Hỗ trợ đang xem xét'**
  String get disputeStepReview;

  /// No description provided for @disputeStepReviewBody.
  ///
  /// In vi, this message translates to:
  /// **'Hai bên trao đổi và gửi thêm bằng chứng ở mục Trao đổi'**
  String get disputeStepReviewBody;

  /// No description provided for @disputeStepOutcome.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả'**
  String get disputeStepOutcome;

  /// No description provided for @disputeStepOutcomeBody.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển cho người nhận, hoàn cho bạn, hoặc chia'**
  String get disputeStepOutcomeBody;

  /// No description provided for @disputeDetailsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả & ảnh'**
  String get disputeDetailsTitle;

  /// No description provided for @disputeThreadTitle.
  ///
  /// In vi, this message translates to:
  /// **'Trao đổi'**
  String get disputeThreadTitle;

  /// No description provided for @disputeThreadHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn cho hỗ trợ…'**
  String get disputeThreadHint;

  /// No description provided for @disputeThreadClosed.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại đã đóng. Cần thêm hỗ trợ? Liên hệ ở mục Trợ giúp.'**
  String get disputeThreadClosed;

  /// No description provided for @disputeSenderSupport.
  ///
  /// In vi, this message translates to:
  /// **'Hỗ trợ'**
  String get disputeSenderSupport;

  /// No description provided for @disputeSenderProvider.
  ///
  /// In vi, this message translates to:
  /// **'{name} · nhiếp ảnh gia'**
  String disputeSenderProvider(String name);

  /// No description provided for @disputeSenderHost.
  ///
  /// In vi, this message translates to:
  /// **'{name} · chủ sự kiện'**
  String disputeSenderHost(String name);

  /// No description provided for @disputeSenderCustomer.
  ///
  /// In vi, this message translates to:
  /// **'{name} · khách'**
  String disputeSenderCustomer(String name);

  /// No description provided for @disputeResolvedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã có kết quả · {when}'**
  String disputeResolvedToast(String when);

  /// No description provided for @disputeOutcome.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả'**
  String get disputeOutcome;

  /// No description provided for @disputeOutcomeRelease.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển tiền cho {name}'**
  String disputeOutcomeRelease(String name);

  /// No description provided for @disputeOutcomeRefund.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn 100%'**
  String get disputeOutcomeRefund;

  /// No description provided for @disputeOutcomeSplit.
  ///
  /// In vi, this message translates to:
  /// **'Chia: hoàn {percent}%'**
  String disputeOutcomeSplit(int percent);

  /// No description provided for @disputeRefundToYou.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn cho bạn'**
  String get disputeRefundToYou;

  /// No description provided for @disputeRefundToCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn cho khách'**
  String get disputeRefundToCustomer;

  /// No description provided for @disputeReleaseTo.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển cho {name}'**
  String disputeReleaseTo(String name);

  /// No description provided for @disputeReleaseToYou.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển cho bạn'**
  String get disputeReleaseToYou;

  /// No description provided for @disputeRefundWhere.
  ///
  /// In vi, this message translates to:
  /// **'Về tài khoản hoặc ví đã thanh toán'**
  String get disputeRefundWhere;

  /// No description provided for @disputeStaffNote.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú của hỗ trợ: {note}'**
  String disputeStaffNote(String note);

  /// No description provided for @disputePlatformName.
  ///
  /// In vi, this message translates to:
  /// **'ứng dụng'**
  String get disputePlatformName;

  /// No description provided for @disputeNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy khiếu nại'**
  String get disputeNotFound;

  /// No description provided for @disputeNotFoundBody.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại này không tồn tại hoặc bạn không có quyền xem.'**
  String get disputeNotFoundBody;

  /// No description provided for @disputeEvidencePhoto.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh bằng chứng {index}'**
  String disputeEvidencePhoto(int index);

  /// No description provided for @settingsPaymentsData.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán và dữ liệu'**
  String get settingsPaymentsData;

  /// No description provided for @settingsPaymentHistory.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sử thanh toán'**
  String get settingsPaymentHistory;

  /// No description provided for @settingsPaymentHistoryBody.
  ///
  /// In vi, this message translates to:
  /// **'Khoản đã trả, đang giữ, đang hoàn'**
  String get settingsPaymentHistoryBody;

  /// No description provided for @paymentsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sử thanh toán'**
  String get paymentsTitle;

  /// No description provided for @paymentsHeld.
  ///
  /// In vi, this message translates to:
  /// **'Đang giữ'**
  String get paymentsHeld;

  /// No description provided for @paymentsRefunding.
  ///
  /// In vi, this message translates to:
  /// **'Đang hoàn'**
  String get paymentsRefunding;

  /// No description provided for @paymentsHeldNote.
  ///
  /// In vi, this message translates to:
  /// **'Tiền bạn trả được trung gian thanh toán giữ, chỉ chuyển cho thợ theo 2 mốc.'**
  String get paymentsHeldNote;

  /// No description provided for @paymentsItems.
  ///
  /// In vi, this message translates to:
  /// **'Các khoản'**
  String get paymentsItems;

  /// No description provided for @paymentsMore.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm'**
  String get paymentsMore;

  /// No description provided for @paymentsEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có khoản thanh toán nào'**
  String get paymentsEmptyTitle;

  /// No description provided for @paymentsEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Khi bạn đặt lịch hay mua vé, các khoản sẽ hiện ở đây.'**
  String get paymentsEmptyBody;

  /// No description provided for @paymentsLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được lịch sử thanh toán'**
  String get paymentsLoadError;

  /// No description provided for @payStatusHeld.
  ///
  /// In vi, this message translates to:
  /// **'Đang giữ'**
  String get payStatusHeld;

  /// No description provided for @payStatusDisputed.
  ///
  /// In vi, this message translates to:
  /// **'Đang khiếu nại'**
  String get payStatusDisputed;

  /// No description provided for @payStatusReleasedBooking.
  ///
  /// In vi, this message translates to:
  /// **'Đã chuyển cho thợ'**
  String get payStatusReleasedBooking;

  /// No description provided for @payStatusReleasedTicket.
  ///
  /// In vi, this message translates to:
  /// **'Đã chuyển cho chủ sự kiện'**
  String get payStatusReleasedTicket;

  /// S22.01: money paid to the platform (S21 fee, platform events); also a closed row whose status this app does not know yet.
  ///
  /// In vi, this message translates to:
  /// **'Đã thanh toán'**
  String get payStatusReleasedPlatform;

  /// No description provided for @payStatusRefunding.
  ///
  /// In vi, this message translates to:
  /// **'Đang hoàn'**
  String get payStatusRefunding;

  /// No description provided for @payStatusNeedsAccount.
  ///
  /// In vi, this message translates to:
  /// **'Cần tài khoản'**
  String get payStatusNeedsAccount;

  /// No description provided for @payStatusRefunded.
  ///
  /// In vi, this message translates to:
  /// **'Đã hoàn'**
  String get payStatusRefunded;

  /// No description provided for @payStatusPartlyRefunded.
  ///
  /// In vi, this message translates to:
  /// **'Đã hoàn một phần'**
  String get payStatusPartlyRefunded;

  /// S22.01 row meta for a payment made today without a shoot day (Chụp ngay, S21 fee).
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay {time}'**
  String payMetaToday(String time);

  /// No description provided for @payMetaSearching.
  ///
  /// In vi, this message translates to:
  /// **'đang tìm thợ'**
  String get payMetaSearching;

  /// No description provided for @payMetaCancelled.
  ///
  /// In vi, this message translates to:
  /// **'đã huỷ'**
  String get payMetaCancelled;

  /// No description provided for @payTitleBooking.
  ///
  /// In vi, this message translates to:
  /// **'{photographer} · {service}'**
  String payTitleBooking(String photographer, String service);

  /// No description provided for @payTitleTicket.
  ///
  /// In vi, this message translates to:
  /// **'{title} · {n} vé'**
  String payTitleTicket(String title, int n);

  /// No description provided for @payTitleInstant.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ngay · {area}'**
  String payTitleInstant(String area);

  /// No description provided for @payDetailPaid.
  ///
  /// In vi, this message translates to:
  /// **'Đã trả'**
  String get payDetailPaid;

  /// No description provided for @payDetailRefundTo.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn về {destination}'**
  String payDetailRefundTo(String destination);

  /// S22.01: a refund line whose destination is not known yet (waiting for the customer's account).
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tiền'**
  String get payDetailRefund;

  /// No description provided for @payDetailWallet.
  ///
  /// In vi, this message translates to:
  /// **'ví {wallet}'**
  String payDetailWallet(String wallet);

  /// No description provided for @payDetailRefundPending.
  ///
  /// In vi, this message translates to:
  /// **'đang xử lý'**
  String get payDetailRefundPending;

  /// No description provided for @payDetailRefundDone.
  ///
  /// In vi, this message translates to:
  /// **'đã về'**
  String get payDetailRefundDone;

  /// No description provided for @payDetailWillGetBack.
  ///
  /// In vi, this message translates to:
  /// **'Sẽ nhận lại'**
  String get payDetailWillGetBack;

  /// No description provided for @payDetailOpenBooking.
  ///
  /// In vi, this message translates to:
  /// **'Xem buổi chụp'**
  String get payDetailOpenBooking;

  /// No description provided for @payDetailOpenTicket.
  ///
  /// In vi, this message translates to:
  /// **'Xem vé'**
  String get payDetailOpenTicket;

  /// No description provided for @payDetailOpenInstant.
  ///
  /// In vi, this message translates to:
  /// **'Xem yêu cầu Chụp ngay'**
  String get payDetailOpenInstant;

  /// No description provided for @settingsPrivacy.
  ///
  /// In vi, this message translates to:
  /// **'Quyền riêng tư & dữ liệu'**
  String get settingsPrivacy;

  /// No description provided for @settingsPrivacyBody.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn hồ sơ, tải bản sao dữ liệu, xoá tài khoản'**
  String get settingsPrivacyBody;

  /// No description provided for @settingsPrivacyBodyCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Tải bản sao dữ liệu, xoá tài khoản'**
  String get settingsPrivacyBodyCustomer;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xoá tài khoản'**
  String get deleteAccountTitle;

  /// No description provided for @deleteBlockedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xoá được tài khoản'**
  String get deleteBlockedTitle;

  /// No description provided for @deleteBlockedBody.
  ///
  /// In vi, this message translates to:
  /// **'Xong các việc dưới đây rồi quay lại.'**
  String get deleteBlockedBody;

  /// No description provided for @deleteBlockBooking.
  ///
  /// In vi, this message translates to:
  /// **'{count} buổi chụp chưa xong'**
  String deleteBlockBooking(int count);

  /// No description provided for @deleteBlockJob.
  ///
  /// In vi, this message translates to:
  /// **'{count} buổi chụp khách đã đặt'**
  String deleteBlockJob(int count);

  /// No description provided for @deleteBlockJobPost.
  ///
  /// In vi, this message translates to:
  /// **'{count} tin tìm thợ đang mở'**
  String deleteBlockJobPost(int count);

  /// No description provided for @deleteBlockJobPostBody.
  ///
  /// In vi, this message translates to:
  /// **'Đóng tin hoặc chọn thợ trước.'**
  String get deleteBlockJobPostBody;

  /// No description provided for @deleteBlockQuote.
  ///
  /// In vi, this message translates to:
  /// **'{count} báo giá đang chờ khách'**
  String deleteBlockQuote(int count);

  /// No description provided for @deleteBlockQuoteBody.
  ///
  /// In vi, this message translates to:
  /// **'Rút báo giá hoặc đợi khách chọn.'**
  String get deleteBlockQuoteBody;

  /// No description provided for @deleteBlockInstant.
  ///
  /// In vi, this message translates to:
  /// **'{count} yêu cầu Chụp ngay chưa xong'**
  String deleteBlockInstant(int count);

  /// No description provided for @deleteBlockStudio.
  ///
  /// In vi, this message translates to:
  /// **'{count} quan hệ studio đang hoạt động'**
  String deleteBlockStudio(int count);

  /// No description provided for @deleteBlockStudioBody.
  ///
  /// In vi, this message translates to:
  /// **'Rời studio hoặc gỡ thành viên trước.'**
  String get deleteBlockStudioBody;

  /// No description provided for @deleteBlockCollab.
  ///
  /// In vi, this message translates to:
  /// **'{count} cộng tác đang mở'**
  String deleteBlockCollab(int count);

  /// No description provided for @deleteBlockCollabBody.
  ///
  /// In vi, this message translates to:
  /// **'Kết thúc cộng tác và xong các việc được giao.'**
  String get deleteBlockCollabBody;

  /// No description provided for @deleteBlockTicket.
  ///
  /// In vi, this message translates to:
  /// **'{count} vé sự kiện chưa diễn ra'**
  String deleteBlockTicket(int count);

  /// No description provided for @deleteBlockEvent.
  ///
  /// In vi, this message translates to:
  /// **'{count} sự kiện bạn tổ chức còn mở'**
  String deleteBlockEvent(int count);

  /// No description provided for @deleteBlockDispute.
  ///
  /// In vi, this message translates to:
  /// **'{count} khiếu nại đang mở'**
  String deleteBlockDispute(int count);

  /// No description provided for @deleteBlockHeld.
  ///
  /// In vi, this message translates to:
  /// **'{amount} đang được giữ'**
  String deleteBlockHeld(String amount);

  /// No description provided for @deleteBlockHeldBody.
  ///
  /// In vi, this message translates to:
  /// **'Đợi tiền được chuyển xong rồi xoá.'**
  String get deleteBlockHeldBody;

  /// No description provided for @deleteBlockRefund.
  ///
  /// In vi, this message translates to:
  /// **'{amount} đang hoàn'**
  String deleteBlockRefund(String amount);

  /// No description provided for @deleteBlockRefundBody.
  ///
  /// In vi, this message translates to:
  /// **'Đợi tiền hoàn về tài khoản của bạn.'**
  String get deleteBlockRefundBody;

  /// No description provided for @deleteBlockEarnings.
  ///
  /// In vi, this message translates to:
  /// **'{amount} chờ chi trả'**
  String deleteBlockEarnings(String amount);

  /// No description provided for @deleteBlockEarningsBody.
  ///
  /// In vi, this message translates to:
  /// **'Thêm tài khoản nhận tiền hoặc đợi lần chi tới.'**
  String get deleteBlockEarningsBody;

  /// No description provided for @deleteConsequencesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khi xoá tài khoản'**
  String get deleteConsequencesTitle;

  /// No description provided for @deleteConsequence1.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản bị khoá ngay; hồ sơ không còn hiện với người khác.'**
  String get deleteConsequence1;

  /// No description provided for @deleteConsequence2.
  ///
  /// In vi, this message translates to:
  /// **'Tin nhắn bạn đã gửi vẫn còn ở phía người nhận, tên hiện là \"Người dùng đã xoá\".'**
  String get deleteConsequence2;

  /// No description provided for @deleteConsequence3.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá bạn đã viết được giữ, không kèm tên.'**
  String get deleteConsequence3;

  /// No description provided for @deleteConsequence4.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sử giao dịch được giữ ẩn danh theo quy định kế toán.'**
  String get deleteConsequence4;

  /// No description provided for @deleteConsequence5.
  ///
  /// In vi, this message translates to:
  /// **'Trong 30 ngày, đăng nhập lại để khôi phục. Sau 30 ngày, hồ sơ, ảnh đại diện, số điện thoại và bài đăng bị xoá hẳn, không khôi phục được.'**
  String get deleteConsequence5;

  /// No description provided for @deleteExportHint.
  ///
  /// In vi, this message translates to:
  /// **'Muốn giữ dữ liệu? Tải bản sao trước khi xoá.'**
  String get deleteExportHint;

  /// No description provided for @deleteExportHintLink.
  ///
  /// In vi, this message translates to:
  /// **'Tải bản sao dữ liệu'**
  String get deleteExportHintLink;

  /// No description provided for @deleteAction.
  ///
  /// In vi, this message translates to:
  /// **'Xoá tài khoản'**
  String get deleteAction;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xoá tài khoản?'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản bị khoá ngay và xoá hẳn sau 30 ngày. Trong 30 ngày, đăng nhập lại để khôi phục. Bạn có thể cần đăng nhập lại để xác nhận.'**
  String get deleteConfirmBody;

  /// No description provided for @deleteConfirmKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ tài khoản'**
  String get deleteConfirmKeep;

  /// No description provided for @deleteAccountDone.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản đã khoá, sẽ xoá hẳn vào {date}.'**
  String deleteAccountDone(String date);

  /// No description provided for @deleteAccountFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xoá được, thử lại sau.'**
  String get deleteAccountFailed;

  /// No description provided for @privacyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quyền riêng tư & dữ liệu'**
  String get privacyTitle;

  /// No description provided for @privacyProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ'**
  String get privacyProfile;

  /// No description provided for @privacyHide.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn hồ sơ khỏi gợi ý và tìm kiếm'**
  String get privacyHide;

  /// No description provided for @privacyHideBody.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ không hiện trong Tìm thợ và gợi ý. Khách cũ vẫn mở được hồ sơ và đặt lại; bài đăng vẫn hiện như thường.'**
  String get privacyHideBody;

  /// No description provided for @privacyData.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu của bạn'**
  String get privacyData;

  /// No description provided for @privacyExport.
  ///
  /// In vi, this message translates to:
  /// **'Tải bản sao dữ liệu'**
  String get privacyExport;

  /// No description provided for @privacyExportBody.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ, đặt lịch, vé, thanh toán, bài đăng, đánh giá và tin nhắn bạn đã gửi, trong một tệp JSON.'**
  String get privacyExportBody;

  /// No description provided for @privacyExportCreate.
  ///
  /// In vi, this message translates to:
  /// **'Tạo bản sao'**
  String get privacyExportCreate;

  /// No description provided for @privacyExportCreating.
  ///
  /// In vi, this message translates to:
  /// **'Đang tạo bản sao…'**
  String get privacyExportCreating;

  /// No description provided for @privacyExportReady.
  ///
  /// In vi, this message translates to:
  /// **'Bản sao tạo lúc {time} · tải được tới {date}'**
  String privacyExportReady(String time, String date);

  /// No description provided for @privacyExportDownload.
  ///
  /// In vi, this message translates to:
  /// **'Tải xuống'**
  String get privacyExportDownload;

  /// No description provided for @privacyExportCooldown.
  ///
  /// In vi, this message translates to:
  /// **'Mỗi 24 giờ tạo được một bản sao.'**
  String get privacyExportCooldown;

  /// No description provided for @privacyExportLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn vừa tạo bản sao, thử lại sau 24 giờ.'**
  String get privacyExportLimit;

  /// No description provided for @privacyExportFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tạo được bản sao, thử lại sau.'**
  String get privacyExportFailed;

  /// No description provided for @privacyDelete.
  ///
  /// In vi, this message translates to:
  /// **'Xoá tài khoản'**
  String get privacyDelete;

  /// No description provided for @restoreAccountTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản đang chờ xoá'**
  String get restoreAccountTitle;

  /// No description provided for @restoreAccountBody.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản của bạn sẽ bị xoá hẳn vào {date}. Khôi phục để dùng tiếp như cũ: hồ sơ, lịch sử và tin nhắn vẫn còn nguyên.'**
  String restoreAccountBody(String date);

  /// No description provided for @restoreAccountAction.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục tài khoản'**
  String get restoreAccountAction;

  /// No description provided for @restoreAccountContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục xoá'**
  String get restoreAccountContinue;

  /// No description provided for @restoreAccountContinueNote.
  ///
  /// In vi, this message translates to:
  /// **'Bạn sẽ được đăng xuất; tài khoản vẫn bị xoá vào {date}.'**
  String restoreAccountContinueNote(String date);

  /// No description provided for @restoreAccountExport.
  ///
  /// In vi, this message translates to:
  /// **'Tải bản sao dữ liệu'**
  String get restoreAccountExport;

  /// No description provided for @restoreAccountDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã khôi phục tài khoản.'**
  String get restoreAccountDone;

  /// No description provided for @restoreAccountExpired.
  ///
  /// In vi, this message translates to:
  /// **'Đã quá 30 ngày, tài khoản không khôi phục được nữa.'**
  String get restoreAccountExpired;

  /// No description provided for @restoreAccountFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa khôi phục được, thử lại sau.'**
  String get restoreAccountFailed;

  /// No description provided for @privacyExportPending.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản đang chờ xoá, không tạo bản sao mới được.'**
  String get privacyExportPending;

  /// S22.03-map: privacyExportBody while spotWalks is on.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ, đặt lịch, vé, thanh toán, bài đăng, đánh giá, tin nhắn bạn đã gửi, bản góp đường đi và lịch sử đồng ý, trong một tệp JSON.'**
  String get privacyExportBodyWalks;

  /// S22.03-map section heading.
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ'**
  String get privacyMap;

  /// S22.03-map switch: collecting walks while a map is open.
  ///
  /// In vi, this message translates to:
  /// **'Góp đường đi khi dùng bản đồ'**
  String get privacyWalks;

  /// S22.03-map switch, second line.
  ///
  /// In vi, this message translates to:
  /// **'Ghi vị trí khi bản đồ đang mở để định hướng và nâng cao trải nghiệm bản đồ điểm chụp. Bạn luôn bấm \"Gửi\" trước khi đường đi rời máy.'**
  String get privacyWalksBody;

  /// S22.03-map: what switching off does.
  ///
  /// In vi, this message translates to:
  /// **'Tắt thì ngừng ghi ngay, xoá bản chưa gửi trên máy và xoá đường đi thô của các bản đã có kết quả. Bản đang chờ duyệt xoá ở \"Đóng góp của tôi\".'**
  String get privacyWalksOff;

  /// S29.07-consent heading. A change of meaning on this screen needs a new walkConsentVersion.
  ///
  /// In vi, this message translates to:
  /// **'Góp đường đi khi dùng bản đồ?'**
  String get s2907_consentTitle;

  /// S29.07-consent; {what} is s2907_consentWhat in bold.
  ///
  /// In vi, this message translates to:
  /// **'Nếu bạn đồng ý, DartBooking ghi {what} của bạn khi bản đồ điểm chụp, bản đồ tìm nhau hoặc dẫn đường đang mở, để định hướng và nâng cao trải nghiệm bản đồ điểm chụp.'**
  String s2907_consentBody(String what);

  /// S29.07-consent: the data collected.
  ///
  /// In vi, this message translates to:
  /// **'vị trí chính xác và thời điểm di chuyển'**
  String get s2907_consentWhat;

  /// S29.07-consent point 1.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi nằm trên máy tới khi bạn bấm \"Gửi\". Bản chưa gửi tự xoá sau 7 ngày.'**
  String get s2907_consentOnPhone;

  /// S29.07-consent point 2.
  ///
  /// In vi, this message translates to:
  /// **'Không ghi khi đã đóng bản đồ, khi app chạy nền hoặc khi bạn đã đăng xuất.'**
  String get s2907_consentWhen;

  /// S29.07-consent point 3.
  ///
  /// In vi, this message translates to:
  /// **'Bản đã gửi: nhân viên có thẩm quyền có thể xem để kiểm tra; đường đi thô xoá sau 30 ngày kể từ khi có kết quả. Tên bạn và giờ bạn đi không công khai, không chia sẻ cho bên quảng cáo.'**
  String get s2907_consentSent;

  /// S29.07-consent point 4.
  ///
  /// In vi, this message translates to:
  /// **'Tắt bất cứ lúc nào ở Cài đặt → Quyền riêng tư. Không đồng ý vẫn dùng được bản đồ, dẫn đường và đặt lịch.'**
  String get s2907_consentOff;

  /// S29.07-consent link to the published policy.
  ///
  /// In vi, this message translates to:
  /// **'Chính sách quyền riêng tư'**
  String get s2907_consentPolicy;

  /// S29.07-consent: no app could open the link.
  ///
  /// In vi, this message translates to:
  /// **'Chưa mở được chính sách, thử lại sau.'**
  String get s2907_consentPolicyError;

  /// S29.07-consent button, same kind and size as s2907_consentYes.
  ///
  /// In vi, this message translates to:
  /// **'Không đồng ý'**
  String get s2907_consentNo;

  /// S29.07-consent button.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý'**
  String get s2907_consentYes;

  /// S29.07-consent Back button, read aloud: leaving is no answer.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại, chưa chọn'**
  String get s2907_consentBack;

  /// Chip on the maps of S29.07, S13.09 and S14.03 while the walk is being kept.
  ///
  /// In vi, this message translates to:
  /// **'Đang góp đường đi'**
  String get walkCollecting;

  /// walkCollecting, read by a screen reader.
  ///
  /// In vi, this message translates to:
  /// **'Đang góp đường đi, mở công tắc trong Quyền riêng tư'**
  String get walkCollectingA11y;

  /// No description provided for @studioMembersTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên'**
  String get studioMembersTitle;

  /// No description provided for @studioMembersRulesA11y.
  ///
  /// In vi, this message translates to:
  /// **'Quy định thành viên'**
  String get studioMembersRulesA11y;

  /// No description provided for @studioMembersQuota.
  ///
  /// In vi, this message translates to:
  /// **'{n}/{max} thợ · còn {k} thao tác hôm nay'**
  String studioMembersQuota(int n, int max, int k);

  /// No description provided for @studioMemberAssigned.
  ///
  /// In vi, this message translates to:
  /// **'{m} việc đang giao'**
  String studioMemberAssigned(int m);

  /// No description provided for @studioMemberNoWork.
  ///
  /// In vi, this message translates to:
  /// **'chưa có việc'**
  String get studioMemberNoWork;

  /// No description provided for @studioMemberOptions.
  ///
  /// In vi, this message translates to:
  /// **'Tuỳ chọn cho {name}'**
  String studioMemberOptions(String name);

  /// No description provided for @studioPendingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ'**
  String get studioPendingTitle;

  /// No description provided for @studioPendingCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} · tối đa 5 lời mời'**
  String studioPendingCount(int n);

  /// No description provided for @studioInviteSentDays.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời đã gửi · Hết hạn sau {n} ngày'**
  String studioInviteSentDays(int n);

  /// No description provided for @studioInviteSentToday.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời đã gửi · Hết hạn trong hôm nay'**
  String get studioInviteSentToday;

  /// No description provided for @studioJoinRequestedAgo.
  ///
  /// In vi, this message translates to:
  /// **'Xin gia nhập · {ago}'**
  String studioJoinRequestedAgo(String ago);

  /// No description provided for @studioAgoNow.
  ///
  /// In vi, this message translates to:
  /// **'vừa xong'**
  String get studioAgoNow;

  /// No description provided for @studioAgoMinutes.
  ///
  /// In vi, this message translates to:
  /// **'{n} phút trước'**
  String studioAgoMinutes(int n);

  /// No description provided for @studioAgoHours.
  ///
  /// In vi, this message translates to:
  /// **'{n} giờ trước'**
  String studioAgoHours(int n);

  /// No description provided for @studioAgoDays.
  ///
  /// In vi, this message translates to:
  /// **'{n} ngày trước'**
  String studioAgoDays(int n);

  /// No description provided for @studioCancelInvite.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ'**
  String get studioCancelInvite;

  /// No description provided for @studioDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get studioDecline;

  /// No description provided for @studioApprove.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt'**
  String get studioApprove;

  /// No description provided for @studioInviteAction.
  ///
  /// In vi, this message translates to:
  /// **'Mời thợ'**
  String get studioInviteAction;

  /// No description provided for @studioMembersEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thành viên'**
  String get studioMembersEmpty;

  /// No description provided for @studioMembersEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Mời thợ ảnh bạn tin tưởng; họ nhận lời là vào studio.'**
  String get studioMembersEmptyBody;

  /// No description provided for @studioRemoveMember.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ khỏi studio'**
  String get studioRemoveMember;

  /// No description provided for @studioRemoveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ {name} khỏi studio?'**
  String studioRemoveTitle(String name);

  /// No description provided for @studioRemoveBody.
  ///
  /// In vi, this message translates to:
  /// **'{name} sẽ không nhận việc của studio nữa và 7 ngày sau mới vào được studio khác.'**
  String studioRemoveBody(String name);

  /// No description provided for @studioRemoveKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get studioRemoveKeep;

  /// No description provided for @studioBusyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Còn {n} buổi chụp được giao'**
  String studioBusyTitle(int n);

  /// No description provided for @studioRemoveBusyBody.
  ///
  /// In vi, this message translates to:
  /// **'Giao các buổi này cho người khác hoặc chờ chụp xong rồi bỏ.'**
  String get studioRemoveBusyBody;

  /// No description provided for @studioSheetClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get studioSheetClose;

  /// No description provided for @studioFullUnverified.
  ///
  /// In vi, this message translates to:
  /// **'Đã đủ 3 thợ. Xác minh doanh nghiệp để nhận tới 30 thợ.'**
  String get studioFullUnverified;

  /// No description provided for @studioFullVerifyAction.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh doanh nghiệp'**
  String get studioFullVerifyAction;

  /// No description provided for @studioQuotaOut.
  ///
  /// In vi, this message translates to:
  /// **'Hết thao tác hôm nay. Thử lại ngày mai.'**
  String get studioQuotaOut;

  /// No description provided for @studioRulesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quy định thành viên'**
  String get studioRulesTitle;

  /// No description provided for @studioRule1.
  ///
  /// In vi, this message translates to:
  /// **'Vào studio cần hai bên đồng ý: studio mời và thợ nhận, hoặc thợ xin và studio duyệt.'**
  String get studioRule1;

  /// No description provided for @studioRule2.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời hết hạn sau 7 ngày, tối đa 5 lời mời chờ.'**
  String get studioRule2;

  /// No description provided for @studioRule3.
  ///
  /// In vi, this message translates to:
  /// **'Mỗi thợ ở tối đa một studio. Rời hoặc bị bỏ thì 7 ngày sau mới vào được studio khác.'**
  String get studioRule3;

  /// No description provided for @studioRule4.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 3 thợ khi studio chưa xác minh doanh nghiệp, 30 khi đã xác minh; tối đa 5 thao tác thành viên mỗi ngày.'**
  String get studioRule4;

  /// No description provided for @studioRule5.
  ///
  /// In vi, this message translates to:
  /// **'Không bỏ được thành viên còn buổi chụp được giao chưa xong.'**
  String get studioRule5;

  /// No description provided for @studioInviteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mời thợ'**
  String get studioInviteTitle;

  /// No description provided for @studioInviteSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm thợ theo tên'**
  String get studioInviteSearch;

  /// No description provided for @studioInviteRowAction.
  ///
  /// In vi, this message translates to:
  /// **'Mời'**
  String get studioInviteRowAction;

  /// No description provided for @studioInviteInStudio.
  ///
  /// In vi, this message translates to:
  /// **'Đang ở {studio}'**
  String studioInviteInStudio(String studio);

  /// No description provided for @studioInviteCooldown.
  ///
  /// In vi, this message translates to:
  /// **'Mời được từ {date}'**
  String studioInviteCooldown(String date);

  /// No description provided for @studioInviteInvited.
  ///
  /// In vi, this message translates to:
  /// **'Đã mời'**
  String get studioInviteInvited;

  /// No description provided for @studioInviteMember.
  ///
  /// In vi, this message translates to:
  /// **'Đã là thành viên'**
  String get studioInviteMember;

  /// No description provided for @studioInviteFootnote.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời hết hạn sau 7 ngày · tối đa 5 lời mời chờ'**
  String get studioInviteFootnote;

  /// No description provided for @studioInviteFullPending.
  ///
  /// In vi, this message translates to:
  /// **'Đã có 5 lời mời chờ'**
  String get studioInviteFullPending;

  /// No description provided for @studioInviteFullMembers.
  ///
  /// In vi, this message translates to:
  /// **'Studio đã đủ {max} thợ'**
  String studioInviteFullMembers(int max);

  /// No description provided for @studioInviteNoResults.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy thợ tên này'**
  String get studioInviteNoResults;

  /// No description provided for @studioInviteDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi lời mời tới {name}'**
  String studioInviteDone(String name);

  /// No description provided for @myStudioTitle.
  ///
  /// In vi, this message translates to:
  /// **'Studio của tôi'**
  String get myStudioTitle;

  /// No description provided for @myStudioSince.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên từ {month} · {m} việc được giao'**
  String myStudioSince(String month, int m);

  /// No description provided for @myStudioSinceOnly.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên từ {month}'**
  String myStudioSinceOnly(String month);

  /// No description provided for @myStudioView.
  ///
  /// In vi, this message translates to:
  /// **'Xem studio'**
  String get myStudioView;

  /// No description provided for @myStudioJobs.
  ///
  /// In vi, this message translates to:
  /// **'Việc studio giao'**
  String get myStudioJobs;

  /// No description provided for @myStudioAssignedBadge.
  ///
  /// In vi, this message translates to:
  /// **'Đã giao'**
  String get myStudioAssignedBadge;

  /// No description provided for @myStudioLeave.
  ///
  /// In vi, this message translates to:
  /// **'Rời studio'**
  String get myStudioLeave;

  /// No description provided for @myStudioInvites.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời'**
  String get myStudioInvites;

  /// No description provided for @myStudioAccept.
  ///
  /// In vi, this message translates to:
  /// **'Nhận'**
  String get myStudioAccept;

  /// No description provided for @myStudioDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get myStudioDecline;

  /// No description provided for @myStudioInviteBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang ở {studio}'**
  String myStudioInviteBlocked(String studio);

  /// No description provided for @myStudioInviteExpires.
  ///
  /// In vi, this message translates to:
  /// **'Hết hạn sau {n} ngày'**
  String myStudioInviteExpires(int n);

  /// No description provided for @myStudioInviteExpiresToday.
  ///
  /// In vi, this message translates to:
  /// **'Hết hạn trong hôm nay'**
  String get myStudioInviteExpiresToday;

  /// No description provided for @myStudioCooldownNote.
  ///
  /// In vi, this message translates to:
  /// **'Rời hoặc bị bỏ khỏi studio thì 7 ngày sau mới vào được studio khác.'**
  String get myStudioCooldownNote;

  /// No description provided for @myStudioNone.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa ở studio nào'**
  String get myStudioNone;

  /// No description provided for @myStudioNoneBody.
  ///
  /// In vi, this message translates to:
  /// **'Studio mời bạn, hoặc bạn xin gia nhập từ hồ sơ studio.'**
  String get myStudioNoneBody;

  /// No description provided for @myStudioRequestPending.
  ///
  /// In vi, this message translates to:
  /// **'Đã xin gia nhập {studio} · chờ duyệt'**
  String myStudioRequestPending(String studio);

  /// No description provided for @myStudioRequestSent.
  ///
  /// In vi, this message translates to:
  /// **'Gửi {ago} · hết hạn sau {n} ngày'**
  String myStudioRequestSent(String ago, int n);

  /// No description provided for @myStudioRequestSentToday.
  ///
  /// In vi, this message translates to:
  /// **'Gửi {ago} · hết hạn trong hôm nay'**
  String myStudioRequestSentToday(String ago);

  /// No description provided for @myStudioRequestCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ'**
  String get myStudioRequestCancel;

  /// No description provided for @myStudioLeaveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Rời {studio}?'**
  String myStudioLeaveTitle(String studio);

  /// No description provided for @myStudioLeaveBody.
  ///
  /// In vi, this message translates to:
  /// **'7 ngày sau bạn mới vào được studio khác, kể cả {studio}.'**
  String myStudioLeaveBody(String studio);

  /// No description provided for @myStudioLeaveKeep.
  ///
  /// In vi, this message translates to:
  /// **'Ở lại'**
  String get myStudioLeaveKeep;

  /// No description provided for @myStudioLeaveBusyBody.
  ///
  /// In vi, this message translates to:
  /// **'Chụp xong hoặc nhờ studio giao người khác rồi rời.'**
  String get myStudioLeaveBusyBody;

  /// No description provided for @settingsStudioMembersQuota.
  ///
  /// In vi, this message translates to:
  /// **'{n}/{max} thợ'**
  String settingsStudioMembersQuota(int n, int max);

  /// No description provided for @settingsMyStudioNone.
  ///
  /// In vi, this message translates to:
  /// **'Chưa ở studio nào'**
  String get settingsMyStudioNone;

  /// No description provided for @studioErr_membership_conflict.
  ///
  /// In vi, this message translates to:
  /// **'Thợ này đang ở một studio khác.'**
  String get studioErr_membership_conflict;

  /// No description provided for @studioErr_cooldown.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đủ 7 ngày kể từ lần rời studio.'**
  String get studioErr_cooldown;

  /// No description provided for @studioErr_member_busy.
  ///
  /// In vi, this message translates to:
  /// **'Còn buổi chụp được giao chưa xong.'**
  String get studioErr_member_busy;

  /// No description provided for @studioErr_studio_full.
  ///
  /// In vi, this message translates to:
  /// **'Studio đã đủ số thợ hoặc đủ 5 lời mời chờ.'**
  String get studioErr_studio_full;

  /// No description provided for @studioErr_rate_limited.
  ///
  /// In vi, this message translates to:
  /// **'Hết thao tác hôm nay. Thử lại ngày mai.'**
  String get studioErr_rate_limited;

  /// No description provided for @studioErr_not_accepting_orders.
  ///
  /// In vi, this message translates to:
  /// **'Thợ này chưa xác minh nên chưa giao việc được.'**
  String get studioErr_not_accepting_orders;

  /// No description provided for @studioErr_day_taken.
  ///
  /// In vi, this message translates to:
  /// **'Thợ này đã bận ngày này.'**
  String get studioErr_day_taken;

  /// No description provided for @studioErr_conflict.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã được xử lý trước đó.'**
  String get studioErr_conflict;

  /// No description provided for @studioErr_generic.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thực hiện được. Thử lại.'**
  String get studioErr_generic;

  /// No description provided for @profileMembersTile.
  ///
  /// In vi, this message translates to:
  /// **'thành viên'**
  String get profileMembersTile;

  /// No description provided for @profileYearsTile.
  ///
  /// In vi, this message translates to:
  /// **'hoạt động'**
  String get profileYearsTile;

  /// No description provided for @profileMembersTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên'**
  String get profileMembersTitle;

  /// No description provided for @profileMembersA11y.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên {studio}'**
  String profileMembersA11y(String studio);

  /// No description provided for @profileMoreMembersA11y.
  ///
  /// In vi, this message translates to:
  /// **'và {n} thành viên khác'**
  String profileMoreMembersA11y(int n);

  /// No description provided for @profileJoinStudio.
  ///
  /// In vi, this message translates to:
  /// **'Xin gia nhập'**
  String get profileJoinStudio;

  /// No description provided for @profileJoinRequested.
  ///
  /// In vi, this message translates to:
  /// **'Đã xin gia nhập'**
  String get profileJoinRequested;

  /// No description provided for @profileJoinSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi yêu cầu tới {studio}'**
  String profileJoinSent(String studio);

  /// No description provided for @profileJoinCooldown.
  ///
  /// In vi, this message translates to:
  /// **'Bạn vào được studio từ {date}'**
  String profileJoinCooldown(String date);

  /// No description provided for @profileMemberOf.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên của {studio}'**
  String profileMemberOf(String studio);

  /// No description provided for @workAssignAction.
  ///
  /// In vi, this message translates to:
  /// **'Giao thợ'**
  String get workAssignAction;

  /// No description provided for @workAssignedTo.
  ///
  /// In vi, this message translates to:
  /// **'Thợ: {name}'**
  String workAssignedTo(String name);

  /// No description provided for @workAssignOverdue.
  ///
  /// In vi, this message translates to:
  /// **'Quá hạn giao thợ'**
  String get workAssignOverdue;

  /// No description provided for @workAssignDeadline.
  ///
  /// In vi, this message translates to:
  /// **'Hạn giao thợ: {deadline}'**
  String workAssignDeadline(String deadline);

  /// No description provided for @workChangeRequested.
  ///
  /// In vi, this message translates to:
  /// **'Khách xin đổi thợ · trả lời trước {time}'**
  String workChangeRequested(String time);

  /// No description provided for @workChangeDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối đổi'**
  String get workChangeDecline;

  /// No description provided for @changeDeclineTitle.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối đổi thợ?'**
  String get changeDeclineTitle;

  /// No description provided for @changeDeclineReason.
  ///
  /// In vi, this message translates to:
  /// **'Lý do (bắt buộc)'**
  String get changeDeclineReason;

  /// No description provided for @changeDeclineBody.
  ///
  /// In vi, this message translates to:
  /// **'Khách sẽ thấy lý do và được huỷ, hoàn 100% nếu không muốn giữ thợ hiện tại.'**
  String get changeDeclineBody;

  /// No description provided for @changeDeclineConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối đổi'**
  String get changeDeclineConfirm;

  /// No description provided for @changeDeclineKeep.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get changeDeclineKeep;

  /// No description provided for @workReturnJob.
  ///
  /// In vi, this message translates to:
  /// **'Trả việc'**
  String get workReturnJob;

  /// No description provided for @returnJobTitle.
  ///
  /// In vi, this message translates to:
  /// **'Trả lại buổi chụp này?'**
  String get returnJobTitle;

  /// No description provided for @returnJobBody.
  ///
  /// In vi, this message translates to:
  /// **'{studio} được báo để giao người khác. Bạn vẫn là thợ của buổi này tới khi studio giao lại.'**
  String returnJobBody(String studio);

  /// No description provided for @returnJobReason.
  ///
  /// In vi, this message translates to:
  /// **'Lý do (tuỳ chọn)'**
  String get returnJobReason;

  /// No description provided for @returnJobConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Trả việc'**
  String get returnJobConfirm;

  /// No description provided for @returnJobKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ việc'**
  String get returnJobKeep;

  /// No description provided for @workReturned.
  ///
  /// In vi, this message translates to:
  /// **'Đã trả việc · chờ studio giao lại'**
  String get workReturned;

  /// No description provided for @workAssigneeReturned.
  ///
  /// In vi, this message translates to:
  /// **'{name} đã trả việc'**
  String workAssigneeReturned(String name);

  /// No description provided for @workAssigneeReturnedNoName.
  ///
  /// In vi, this message translates to:
  /// **'Thợ đã trả việc'**
  String get workAssigneeReturnedNoName;

  /// No description provided for @assignTitle.
  ///
  /// In vi, this message translates to:
  /// **'Giao thợ'**
  String get assignTitle;

  /// No description provided for @assignSummary.
  ///
  /// In vi, this message translates to:
  /// **'{service} · {day} · {start}–{end}'**
  String assignSummary(String service, String day, String start, String end);

  /// No description provided for @assignDeadline.
  ///
  /// In vi, this message translates to:
  /// **'Hạn giao thợ: {deadline} (còn {left})'**
  String assignDeadline(String deadline, String left);

  /// No description provided for @assignDeadlinePassed.
  ///
  /// In vi, this message translates to:
  /// **'Đã quá hạn giao thợ ({deadline})'**
  String assignDeadlinePassed(String deadline);

  /// No description provided for @assignLeftDays.
  ///
  /// In vi, this message translates to:
  /// **'{n} ngày'**
  String assignLeftDays(int n);

  /// No description provided for @assignLeftHours.
  ///
  /// In vi, this message translates to:
  /// **'{n} giờ'**
  String assignLeftHours(int n);

  /// No description provided for @assignFree.
  ///
  /// In vi, this message translates to:
  /// **'Rảnh'**
  String get assignFree;

  /// No description provided for @assignBusy.
  ///
  /// In vi, this message translates to:
  /// **'Bận {start}–{end}'**
  String assignBusy(String start, String end);

  /// No description provided for @assignBusyAllDay.
  ///
  /// In vi, this message translates to:
  /// **'Bận cả ngày'**
  String get assignBusyAllDay;

  /// No description provided for @assignUnverified.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xác minh'**
  String get assignUnverified;

  /// No description provided for @assignCurrent.
  ///
  /// In vi, this message translates to:
  /// **'Đang giao'**
  String get assignCurrent;

  /// No description provided for @assignNote.
  ///
  /// In vi, this message translates to:
  /// **'Khách được báo ngay; {name} vào nhóm chat của buổi chụp.'**
  String assignNote(String name);

  /// No description provided for @assignLateWarning.
  ///
  /// In vi, this message translates to:
  /// **'Còn dưới 24 giờ: đổi thợ lúc này thì khách được huỷ và hoàn 100%.'**
  String get assignLateWarning;

  /// No description provided for @assignAction.
  ///
  /// In vi, this message translates to:
  /// **'Giao cho {name}'**
  String assignAction(String name);

  /// No description provided for @assignNoMembers.
  ///
  /// In vi, this message translates to:
  /// **'Studio chưa có thành viên nào để giao.'**
  String get assignNoMembers;

  /// No description provided for @assignPickerA11y.
  ///
  /// In vi, this message translates to:
  /// **'Chọn thợ chụp'**
  String get assignPickerA11y;

  /// No description provided for @changeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xin đổi thợ chụp'**
  String get changeTitle;

  /// No description provided for @changeCurrent.
  ///
  /// In vi, this message translates to:
  /// **'Thợ hiện tại'**
  String get changeCurrent;

  /// No description provided for @changeReasonLabel.
  ///
  /// In vi, this message translates to:
  /// **'Lý do (tuỳ chọn)'**
  String get changeReasonLabel;

  /// No description provided for @changeNoteRespond.
  ///
  /// In vi, this message translates to:
  /// **'Studio trả lời trong 6 giờ.'**
  String get changeNoteRespond;

  /// No description provided for @changeNoteRefund.
  ///
  /// In vi, this message translates to:
  /// **'Nếu studio từ chối hoặc không trả lời, bạn được huỷ và hoàn 100%.'**
  String get changeNoteRefund;

  /// No description provided for @changeOnce.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chỉ xin đổi được 1 lần.'**
  String get changeOnce;

  /// No description provided for @changeSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi yêu cầu đổi'**
  String get changeSend;

  /// No description provided for @changeSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi yêu cầu đổi thợ'**
  String get changeSent;

  /// No description provided for @assigneeSection.
  ///
  /// In vi, this message translates to:
  /// **'Thợ chụp cho bạn'**
  String get assigneeSection;

  /// No description provided for @assigneeAssignedOn.
  ///
  /// In vi, this message translates to:
  /// **'Giao {date}'**
  String assigneeAssignedOn(String date);

  /// No description provided for @assigneeWaiting.
  ///
  /// In vi, this message translates to:
  /// **'Studio sẽ báo thợ chụp trước {deadline}'**
  String assigneeWaiting(String deadline);

  /// No description provided for @assigneeMeta.
  ///
  /// In vi, this message translates to:
  /// **'{shoots} buổi · thợ của {studio}'**
  String assigneeMeta(int shoots, String studio);

  /// No description provided for @assigneeViewProfile.
  ///
  /// In vi, this message translates to:
  /// **'Xem hồ sơ'**
  String get assigneeViewProfile;

  /// No description provided for @assigneeChange.
  ///
  /// In vi, this message translates to:
  /// **'Xin đổi thợ (1 lần)'**
  String get assigneeChange;

  /// No description provided for @assigneeChangePending.
  ///
  /// In vi, this message translates to:
  /// **'Đã xin đổi · chờ studio'**
  String get assigneeChangePending;

  /// No description provided for @assigneeOverdueLabel.
  ///
  /// In vi, this message translates to:
  /// **'Quá hạn'**
  String get assigneeOverdueLabel;

  /// No description provided for @assigneeOverdueTitle.
  ///
  /// In vi, this message translates to:
  /// **'Studio chưa báo thợ chụp đúng hạn (trước {deadline})'**
  String assigneeOverdueTitle(String deadline);

  /// No description provided for @assigneeOverdueBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có thể chờ thêm hoặc huỷ và được hoàn 100%.'**
  String get assigneeOverdueBody;

  /// No description provided for @assigneeCancelFull.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ và hoàn 100%'**
  String get assigneeCancelFull;

  /// No description provided for @assigneeReminded.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhắc {studio} lúc {first} và {second}.'**
  String assigneeReminded(String studio, String first, String second);

  /// No description provided for @assigneeChangeDeclinedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Studio không đổi thợ chụp'**
  String get assigneeChangeDeclinedTitle;

  /// No description provided for @assigneeChangeDeclinedBody.
  ///
  /// In vi, this message translates to:
  /// **'Lý do: {reason}. Bạn giữ thợ hiện tại hoặc huỷ và được hoàn 100%.'**
  String assigneeChangeDeclinedBody(String reason);

  /// No description provided for @assigneeChangeExpiredTitle.
  ///
  /// In vi, this message translates to:
  /// **'Studio chưa trả lời yêu cầu đổi thợ'**
  String get assigneeChangeExpiredTitle;

  /// No description provided for @assigneeChangeExpiredBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn giữ thợ hiện tại hoặc huỷ và được hoàn 100%.'**
  String get assigneeChangeExpiredBody;

  /// No description provided for @assigneeLateReassignTitle.
  ///
  /// In vi, this message translates to:
  /// **'Studio đã đổi thợ khi còn dưới 24 giờ'**
  String get assigneeLateReassignTitle;

  /// No description provided for @assigneeLateReassignBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có thể huỷ và được hoàn 100%.'**
  String get assigneeLateReassignBody;

  /// No description provided for @timelineAssigned.
  ///
  /// In vi, this message translates to:
  /// **'Đã giao thợ chụp'**
  String get timelineAssigned;

  /// No description provided for @timelineAssignedBody.
  ///
  /// In vi, this message translates to:
  /// **'{name} đã vào nhóm chat của buổi chụp'**
  String timelineAssignedBody(String name);

  /// No description provided for @timelineAwaitAssign.
  ///
  /// In vi, this message translates to:
  /// **'Chờ studio giao thợ chụp'**
  String get timelineAwaitAssign;

  /// No description provided for @timelineAwaitAssignBody.
  ///
  /// In vi, this message translates to:
  /// **'Quá hạn từ {deadline}'**
  String timelineAwaitAssignBody(String deadline);

  /// No description provided for @detailMessageStudio.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn studio'**
  String get detailMessageStudio;

  /// No description provided for @cancelStudioFaultTitle.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ và hoàn 100%?'**
  String get cancelStudioFaultTitle;

  /// No description provided for @cancelStudioFaultLine.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn 100% số đã trả'**
  String get cancelStudioFaultLine;

  /// No description provided for @cancelStudioFaultBody.
  ///
  /// In vi, this message translates to:
  /// **'Studio chưa giữ đúng cam kết về thợ chụp nên bạn được hoàn toàn bộ số đã trả.'**
  String get cancelStudioFaultBody;

  /// No description provided for @cancelStudioFaultConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ và hoàn 100%'**
  String get cancelStudioFaultConfirm;

  /// No description provided for @cancelStudioFaultKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lịch'**
  String get cancelStudioFaultKeep;

  /// No description provided for @reviewCardAssignee.
  ///
  /// In vi, this message translates to:
  /// **'{day} · thợ {name}'**
  String reviewCardAssignee(String day, String name);

  /// No description provided for @reviewBlockAssignee.
  ///
  /// In vi, this message translates to:
  /// **'Thợ {name}'**
  String reviewBlockAssignee(String name);

  /// No description provided for @reviewBlockAssigneeNote.
  ///
  /// In vi, this message translates to:
  /// **'Tính cho hồ sơ thợ'**
  String get reviewBlockAssigneeNote;

  /// No description provided for @reviewBlockStudioNote.
  ///
  /// In vi, this message translates to:
  /// **'Tính cho studio'**
  String get reviewBlockStudioNote;

  /// No description provided for @reviewNoteForAssignee.
  ///
  /// In vi, this message translates to:
  /// **'Nhận xét cho thợ'**
  String get reviewNoteForAssignee;

  /// No description provided for @reviewNoteForStudio.
  ///
  /// In vi, this message translates to:
  /// **'Nhận xét cho studio'**
  String get reviewNoteForStudio;

  /// No description provided for @reviewSubmitTwo.
  ///
  /// In vi, this message translates to:
  /// **'Gửi 2 đánh giá'**
  String get reviewSubmitTwo;

  /// No description provided for @reviewMissingAssignee.
  ///
  /// In vi, this message translates to:
  /// **'Còn thiếu đánh giá cho thợ'**
  String get reviewMissingAssignee;

  /// No description provided for @reviewMissingStudio.
  ///
  /// In vi, this message translates to:
  /// **'Còn thiếu đánh giá cho studio'**
  String get reviewMissingStudio;

  /// No description provided for @reviewStudioReason_late_assignment.
  ///
  /// In vi, this message translates to:
  /// **'Báo thợ trễ'**
  String get reviewStudioReason_late_assignment;

  /// No description provided for @reviewStudioReason_slow_response.
  ///
  /// In vi, this message translates to:
  /// **'Tư vấn chậm'**
  String get reviewStudioReason_slow_response;

  /// No description provided for @reviewStudioReason_price_changed.
  ///
  /// In vi, this message translates to:
  /// **'Đổi giá'**
  String get reviewStudioReason_price_changed;

  /// No description provided for @reviewStudioReason_poor_assignment.
  ///
  /// In vi, this message translates to:
  /// **'Giao thợ không hợp'**
  String get reviewStudioReason_poor_assignment;

  /// No description provided for @reviewStudioReason_other.
  ///
  /// In vi, this message translates to:
  /// **'Khác'**
  String get reviewStudioReason_other;

  /// No description provided for @reviewA11yTomatoFor.
  ///
  /// In vi, this message translates to:
  /// **'Ném cà chua cho {who}, {n} trên 10'**
  String reviewA11yTomatoFor(String who, int n);

  /// No description provided for @reviewA11yBrickFor.
  ///
  /// In vi, this message translates to:
  /// **'Ném gạch cho {who}, {n} trên 10'**
  String reviewA11yBrickFor(String who, int n);

  /// No description provided for @reviewShotBy.
  ///
  /// In vi, this message translates to:
  /// **'Chụp bởi {name}'**
  String reviewShotBy(String name);

  /// No description provided for @reviewViaStudio.
  ///
  /// In vi, this message translates to:
  /// **'Qua {studio}'**
  String reviewViaStudio(String studio);

  /// No description provided for @reviewWhoAssignee.
  ///
  /// In vi, this message translates to:
  /// **'thợ'**
  String get reviewWhoAssignee;

  /// No description provided for @reviewWhoStudio.
  ///
  /// In vi, this message translates to:
  /// **'studio'**
  String get reviewWhoStudio;

  /// No description provided for @reviewGroupAssigneeA11y.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá thợ {name}'**
  String reviewGroupAssigneeA11y(String name);

  /// No description provided for @reviewGroupStudioA11y.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá {studio}'**
  String reviewGroupStudioA11y(String studio);

  /// No description provided for @reviewNoAssigneeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đánh giá được'**
  String get reviewNoAssigneeTitle;

  /// No description provided for @reviewNoAssigneeBody.
  ///
  /// In vi, this message translates to:
  /// **'Studio chưa giao thợ chụp cho buổi này.'**
  String get reviewNoAssigneeBody;

  /// No description provided for @homeHotSpotsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp đang hot'**
  String get homeHotSpotsTitle;

  /// No description provided for @homeHotSpots.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp đang hot'**
  String get homeHotSpots;

  /// No description provided for @homeHotSpotsSeeAll.
  ///
  /// In vi, this message translates to:
  /// **'Xem tất cả'**
  String get homeHotSpotsSeeAll;

  /// No description provided for @homeSpotProvidersWeek.
  ///
  /// In vi, this message translates to:
  /// **'{count} thợ nhận chụp tuần này'**
  String homeSpotProvidersWeek(int count);

  /// No description provided for @spotProvidersThisWeek.
  ///
  /// In vi, this message translates to:
  /// **'{count} thợ nhận chụp tuần này'**
  String spotProvidersThisWeek(int count);

  /// No description provided for @exploreNearbySpotsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp gần bạn'**
  String get exploreNearbySpotsTitle;

  /// No description provided for @exploreSpotsNearby.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp gần bạn'**
  String get exploreSpotsNearby;

  /// No description provided for @exploreSpotSectionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp'**
  String get exploreSpotSectionTitle;

  /// No description provided for @spotsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp'**
  String get spotsTitle;

  /// No description provided for @spotsFilterArea.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực'**
  String get spotsFilterArea;

  /// No description provided for @spotsFilterAllAreas.
  ///
  /// In vi, this message translates to:
  /// **'Mọi khu vực'**
  String get spotsFilterAllAreas;

  /// No description provided for @spotsFilterInSeason.
  ///
  /// In vi, this message translates to:
  /// **'Đang vào mùa'**
  String get spotsFilterInSeason;

  /// No description provided for @spotsFilterWeekend.
  ///
  /// In vi, this message translates to:
  /// **'Cuối tuần này có thợ'**
  String get spotsFilterWeekend;

  /// No description provided for @spotsInSeasonCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} điểm đang vào mùa'**
  String spotsInSeasonCount(int count);

  /// No description provided for @spotsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có điểm chụp nào ở khu vực này'**
  String get spotsEmpty;

  /// No description provided for @spotsLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được điểm chụp.'**
  String get spotsLoadError;

  /// No description provided for @spotInSeason.
  ///
  /// In vi, this message translates to:
  /// **'Đang vào mùa'**
  String get spotInSeason;

  /// No description provided for @spotInSeasonUntil.
  ///
  /// In vi, this message translates to:
  /// **'Đang vào mùa · tới cuối tháng {month}'**
  String spotInSeasonUntil(int month);

  /// No description provided for @spotSeasonEnding.
  ///
  /// In vi, this message translates to:
  /// **'Đang vào mùa · tới cuối tháng {month}'**
  String spotSeasonEnding(int month);

  /// No description provided for @spotSeasonRange.
  ///
  /// In vi, this message translates to:
  /// **'Mùa đẹp: tháng {from}–{to}'**
  String spotSeasonRange(int from, int to);

  /// No description provided for @spotSeasonList.
  ///
  /// In vi, this message translates to:
  /// **'Mùa đẹp: tháng {months}'**
  String spotSeasonList(String months);

  /// No description provided for @spotSeasonBest.
  ///
  /// In vi, this message translates to:
  /// **'Mùa đẹp: {range}'**
  String spotSeasonBest(String range);

  /// No description provided for @spotSeasonAllYear.
  ///
  /// In vi, this message translates to:
  /// **'Đẹp quanh năm'**
  String get spotSeasonAllYear;

  /// No description provided for @spotPhotoAlt.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh chụp tại {name}'**
  String spotPhotoAlt(String name);

  /// No description provided for @spotArchivedBand.
  ///
  /// In vi, this message translates to:
  /// **'Điểm này không còn nhận lịch mới'**
  String get spotArchivedBand;

  /// No description provided for @spotArchivedNotice.
  ///
  /// In vi, this message translates to:
  /// **'Điểm này không còn nhận lịch mới'**
  String get spotArchivedNotice;

  /// No description provided for @spotsCardStats.
  ///
  /// In vi, this message translates to:
  /// **'{providers} thợ · {events} sự kiện sắp tới'**
  String spotsCardStats(int providers, int events);

  /// No description provided for @spotCardStats.
  ///
  /// In vi, this message translates to:
  /// **'{providers} thợ · {events} sự kiện sắp tới'**
  String spotCardStats(int providers, int events);

  /// No description provided for @spotAvailableLabel.
  ///
  /// In vi, this message translates to:
  /// **'Có mặt {day} · {start}–{end}'**
  String spotAvailableLabel(String day, String start, String end);

  /// No description provided for @spotProviderAvailable.
  ///
  /// In vi, this message translates to:
  /// **'Có mặt {day} · {start}–{end}'**
  String spotProviderAvailable(String day, String start, String end);

  /// No description provided for @spotShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ'**
  String get spotShare;

  /// No description provided for @spotLinkCopied.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép liên kết điểm chụp'**
  String get spotLinkCopied;

  /// No description provided for @spotCopiedLink.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép liên kết điểm chụp'**
  String get spotCopiedLink;

  /// No description provided for @spotTipsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mẹo chụp'**
  String get spotTipsTitle;

  /// No description provided for @spotDirections.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ đường'**
  String get spotDirections;

  /// No description provided for @spotProvidersTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thợ nhận chụp ở đây'**
  String get spotProvidersTitle;

  /// No description provided for @spotToday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay'**
  String get spotToday;

  /// No description provided for @spotDayToday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay'**
  String get spotDayToday;

  /// No description provided for @spotPickDate.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày'**
  String get spotPickDate;

  /// No description provided for @spotDayPick.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày'**
  String get spotDayPick;

  /// No description provided for @spotBook.
  ///
  /// In vi, this message translates to:
  /// **'Đặt'**
  String get spotBook;

  /// No description provided for @spotProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ'**
  String get spotProfile;

  /// No description provided for @spotOffersTitle.
  ///
  /// In vi, this message translates to:
  /// **'Gói chụp tại điểm'**
  String get spotOffersTitle;

  /// No description provided for @spotOfferLine.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {price} · còn {count} suất {day}'**
  String spotOfferLine(String name, String price, int count, String day);

  /// No description provided for @spotOfferFull.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {price} · hết suất {day}'**
  String spotOfferFull(String name, String price, String day);

  /// No description provided for @spotPickSlot.
  ///
  /// In vi, this message translates to:
  /// **'Chọn suất'**
  String get spotPickSlot;

  /// No description provided for @spotEventsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện ở đây'**
  String get spotEventsTitle;

  /// No description provided for @spotPhotosTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh chụp ở đây'**
  String get spotPhotosTitle;

  /// No description provided for @spotPhotosCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} bài'**
  String spotPhotosCount(int count);

  /// No description provided for @spotNoProviderDay.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thợ nhận chụp ngày này · Xem ngày khác'**
  String get spotNoProviderDay;

  /// No description provided for @spotEmptyDayTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thợ nhận chụp ngày này'**
  String get spotEmptyDayTitle;

  /// No description provided for @spotEmptyDayAction.
  ///
  /// In vi, this message translates to:
  /// **'Xem ngày khác'**
  String get spotEmptyDayAction;

  /// No description provided for @spotProviderHint.
  ///
  /// In vi, this message translates to:
  /// **'Bạn là thợ ảnh? Thêm lịch chụp ở điểm này trong Công việc.'**
  String get spotProviderHint;

  /// No description provided for @spotNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy điểm chụp.'**
  String get spotNotFound;

  /// No description provided for @spotPriceFrom.
  ///
  /// In vi, this message translates to:
  /// **'từ {price}'**
  String spotPriceFrom(String price);

  /// No description provided for @spotFreeSlotsCount.
  ///
  /// In vi, this message translates to:
  /// **'Còn {count} suất {day}'**
  String spotFreeSlotsCount(int count, String day);

  /// No description provided for @spotSlotsFull.
  ///
  /// In vi, this message translates to:
  /// **'Hết suất'**
  String get spotSlotsFull;

  /// No description provided for @spotSeeMore.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm'**
  String get spotSeeMore;

  /// No description provided for @slotPickTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn suất'**
  String get slotPickTitle;

  /// No description provided for @slotTaken.
  ///
  /// In vi, this message translates to:
  /// **'Đã kín'**
  String get slotTaken;

  /// No description provided for @slotContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục · {price}'**
  String slotContinue(String price);

  /// No description provided for @slotTakenError.
  ///
  /// In vi, this message translates to:
  /// **'Suất này vừa có người đặt. Chọn suất khác.'**
  String get slotTakenError;

  /// No description provided for @slotPickDayLine.
  ///
  /// In vi, this message translates to:
  /// **'{day} · còn {free} / {total} suất'**
  String slotPickDayLine(String day, int free, int total);

  /// No description provided for @slotPickOfferMeta.
  ///
  /// In vi, this message translates to:
  /// **'Tại {spot} · {edited} ảnh chỉnh · giao trong {days} ngày. Gói chia suất không kèm dịch vụ đi kèm.'**
  String slotPickOfferMeta(String spot, int edited, int days);

  /// No description provided for @slotPickDays.
  ///
  /// In vi, this message translates to:
  /// **'Ngày chụp'**
  String get slotPickDays;

  /// No description provided for @slotPickTimes.
  ///
  /// In vi, this message translates to:
  /// **'Giờ bắt đầu'**
  String get slotPickTimes;

  /// No description provided for @bookAtSpot.
  ///
  /// In vi, this message translates to:
  /// **'Tại {spot}'**
  String bookAtSpot(String spot);

  /// No description provided for @bookSpotPlaceLocked.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm là điểm chụp, không đổi được.'**
  String get bookSpotPlaceLocked;

  /// No description provided for @bookSpotScheduleLine.
  ///
  /// In vi, this message translates to:
  /// **'Lịch tại điểm · {days} · {start}–{end}'**
  String bookSpotScheduleLine(String days, String start, String end);

  /// No description provided for @bookSpotEndsAt.
  ///
  /// In vi, this message translates to:
  /// **'{start}–{end} · chỉ giờ còn trống trong khung {from}–{to} của {name}'**
  String bookSpotEndsAt(
    String start,
    String end,
    String from,
    String to,
    String name,
  );

  /// No description provided for @bookSpotDaysOnly.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ ngày có lịch tại điểm'**
  String get bookSpotDaysOnly;

  /// No description provided for @bookOutsideSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Lịch tại điểm vừa thay đổi. Chọn lại ngày giờ.'**
  String get bookOutsideSchedule;

  /// No description provided for @bookSlotTaken.
  ///
  /// In vi, this message translates to:
  /// **'Giờ này vừa có người đặt. Chọn giờ khác.'**
  String get bookSlotTaken;

  /// No description provided for @bookSpotArchived.
  ///
  /// In vi, this message translates to:
  /// **'Điểm này không còn nhận lịch mới.'**
  String get bookSpotArchived;

  /// No description provided for @spotSchedulesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lịch tại điểm'**
  String get spotSchedulesTitle;

  /// No description provided for @spotSchedulesOpenCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} / 8 lịch đang mở'**
  String spotSchedulesOpenCount(int count);

  /// No description provided for @spotSchedulesAdd.
  ///
  /// In vi, this message translates to:
  /// **'Thêm lịch tại điểm'**
  String get spotSchedulesAdd;

  /// No description provided for @spotSchedulesVerify.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh để mở lịch'**
  String get spotSchedulesVerify;

  /// No description provided for @spotSchedulesEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có lịch tại điểm'**
  String get spotSchedulesEmptyTitle;

  /// No description provided for @spotSchedulesEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Chọn một điểm chụp đang hot và mở lịch cuối tuần để khách đặt.'**
  String get spotSchedulesEmptyBody;

  /// No description provided for @spotSchedulesRule.
  ///
  /// In vi, this message translates to:
  /// **'Ngày tại điểm chỉ nhận booking ở điểm đó, nhiều booking không chồng giờ. Ngày đó bạn không nhận booking ở nơi khác.'**
  String get spotSchedulesRule;

  /// No description provided for @spotScheduleDaysRange.
  ///
  /// In vi, this message translates to:
  /// **'{weekdays} · {from}–{to}'**
  String spotScheduleDaysRange(String weekdays, String from, String to);

  /// No description provided for @spotScheduleDays.
  ///
  /// In vi, this message translates to:
  /// **'{count} ngày · {start}–{end}'**
  String spotScheduleDays(int count, String start, String end);

  /// No description provided for @spotScheduleSummary.
  ///
  /// In vi, this message translates to:
  /// **'{days} · {packages}'**
  String spotScheduleSummary(String days, String packages);

  /// No description provided for @spotSchedulePackagesCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} gói'**
  String spotSchedulePackagesCount(int count);

  /// No description provided for @spotSchedulePackagesAll.
  ///
  /// In vi, this message translates to:
  /// **'mọi gói'**
  String get spotSchedulePackagesAll;

  /// No description provided for @spotScheduleDayCount.
  ///
  /// In vi, this message translates to:
  /// **'{day} · {count} booking'**
  String spotScheduleDayCount(String day, int count);

  /// No description provided for @spotScheduleMoreDays.
  ///
  /// In vi, this message translates to:
  /// **'+{count} ngày'**
  String spotScheduleMoreDays(int count);

  /// No description provided for @spotScheduleDayCountsLabel.
  ///
  /// In vi, this message translates to:
  /// **'Booking theo ngày'**
  String get spotScheduleDayCountsLabel;

  /// No description provided for @spotScheduleNoBookings.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có booking'**
  String get spotScheduleNoBookings;

  /// No description provided for @spotScheduleNoOffers.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có gói chia suất'**
  String get spotScheduleNoOffers;

  /// No description provided for @spotScheduleNoBookingsNoOffers.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có booking · chưa có gói chia suất'**
  String get spotScheduleNoBookingsNoOffers;

  /// No description provided for @spotScheduleOfferMeta.
  ///
  /// In vi, this message translates to:
  /// **'{price} · {count} suất/ngày'**
  String spotScheduleOfferMeta(String price, int count);

  /// No description provided for @spotScheduleEdit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa'**
  String get spotScheduleEdit;

  /// No description provided for @spotScheduleOffersAction.
  ///
  /// In vi, this message translates to:
  /// **'Gói chia suất'**
  String get spotScheduleOffersAction;

  /// No description provided for @spotScheduleCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ lịch'**
  String get spotScheduleCancel;

  /// No description provided for @spotScheduleCancelTitle.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ lịch tại {spot}?'**
  String spotScheduleCancelTitle(String spot);

  /// No description provided for @spotScheduleCancelBody.
  ///
  /// In vi, this message translates to:
  /// **'Khách sẽ không đặt được các ngày còn lại của lịch này.'**
  String get spotScheduleCancelBody;

  /// No description provided for @spotScheduleCancelConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ lịch'**
  String get spotScheduleCancelConfirm;

  /// No description provided for @spotScheduleCancelKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get spotScheduleCancelKeep;

  /// No description provided for @spotScheduleHasBookings.
  ///
  /// In vi, this message translates to:
  /// **'Còn {count} booking ngày {day}. Liên hệ khách hoặc huỷ từng booking (khách được hoàn 100%).'**
  String spotScheduleHasBookings(int count, String day);

  /// No description provided for @spotScheduleCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ lịch tại điểm'**
  String get spotScheduleCancelled;

  /// No description provided for @spotScheduleCancelFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không huỷ được lịch. Thử lại.'**
  String get spotScheduleCancelFailed;

  /// No description provided for @spotScheduleNewTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thêm lịch tại điểm'**
  String get spotScheduleNewTitle;

  /// No description provided for @spotScheduleEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sửa lịch tại điểm'**
  String get spotScheduleEditTitle;

  /// No description provided for @spotScheduleLimitCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} / 8'**
  String spotScheduleLimitCount(int count);

  /// No description provided for @spotScheduleSpot.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp'**
  String get spotScheduleSpot;

  /// No description provided for @spotScheduleSpotPick.
  ///
  /// In vi, this message translates to:
  /// **'Chọn điểm chụp'**
  String get spotScheduleSpotPick;

  /// No description provided for @spotScheduleSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm theo tên điểm'**
  String get spotScheduleSearch;

  /// No description provided for @spotScheduleSpotNone.
  ///
  /// In vi, this message translates to:
  /// **'Không có điểm nào khớp'**
  String get spotScheduleSpotNone;

  /// No description provided for @spotScheduleSpotRequired.
  ///
  /// In vi, this message translates to:
  /// **'Chọn một điểm chụp'**
  String get spotScheduleSpotRequired;

  /// No description provided for @spotScheduleMember.
  ///
  /// In vi, this message translates to:
  /// **'Thợ chụp'**
  String get spotScheduleMember;

  /// No description provided for @spotScheduleMemberRequired.
  ///
  /// In vi, this message translates to:
  /// **'Chọn thợ chụp ở điểm này'**
  String get spotScheduleMemberRequired;

  /// No description provided for @spotScheduleNoMembers.
  ///
  /// In vi, this message translates to:
  /// **'Studio chưa có thợ để giao lịch.'**
  String get spotScheduleNoMembers;

  /// No description provided for @spotScheduleMemberNotAccepting.
  ///
  /// In vi, this message translates to:
  /// **'Thợ này chưa được duyệt nhận đơn. Chọn thợ khác.'**
  String get spotScheduleMemberNotAccepting;

  /// No description provided for @spotScheduleDaysLabel.
  ///
  /// In vi, this message translates to:
  /// **'Ngày'**
  String get spotScheduleDaysLabel;

  /// No description provided for @spotScheduleRepeat.
  ///
  /// In vi, this message translates to:
  /// **'Lặp lại'**
  String get spotScheduleRepeat;

  /// No description provided for @spotSchedulePickDays.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày'**
  String get spotSchedulePickDays;

  /// No description provided for @spotScheduleWeekdays.
  ///
  /// In vi, this message translates to:
  /// **'Thứ trong tuần'**
  String get spotScheduleWeekdays;

  /// No description provided for @spotScheduleFrom.
  ///
  /// In vi, this message translates to:
  /// **'Từ ngày'**
  String get spotScheduleFrom;

  /// No description provided for @spotScheduleTo.
  ///
  /// In vi, this message translates to:
  /// **'Tới ngày'**
  String get spotScheduleTo;

  /// No description provided for @spotScheduleStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu'**
  String get spotScheduleStart;

  /// No description provided for @spotScheduleEnd.
  ///
  /// In vi, this message translates to:
  /// **'Kết thúc'**
  String get spotScheduleEnd;

  /// No description provided for @spotSchedulePackages.
  ///
  /// In vi, this message translates to:
  /// **'Gói đặt được'**
  String get spotSchedulePackages;

  /// No description provided for @spotScheduleAllPackages.
  ///
  /// In vi, this message translates to:
  /// **'Mọi gói đang bật'**
  String get spotScheduleAllPackages;

  /// S29.04 (be#175) switch: the first booking of a session keeps the session at this spot.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ nhận tại điểm này trong buổi'**
  String get spotScheduleFixedSpot;

  /// No description provided for @spotScheduleFixedSpotOn.
  ///
  /// In vi, this message translates to:
  /// **'Khi đã có khách ở đây, các điểm khác không nhận khách trong cùng buổi (sáng, chiều, tối).'**
  String get spotScheduleFixedSpotOn;

  /// No description provided for @spotScheduleFixedSpotOff.
  ///
  /// In vi, this message translates to:
  /// **'Giữa hai điểm luôn có thời gian di chuyển, ít nhất 45 phút. Điểm quá xa (trên 4 km ở TP.HCM, Hà Nội, Đà Nẵng) không nhận khách trong cùng ngày.'**
  String get spotScheduleFixedSpotOff;

  /// No description provided for @spotScheduleConflictBooked.
  ///
  /// In vi, this message translates to:
  /// **'{day} đã có booking ở nơi khác.'**
  String spotScheduleConflictBooked(String day);

  /// No description provided for @spotScheduleConflictPending.
  ///
  /// In vi, this message translates to:
  /// **'{day} đang có booking chờ nhận.'**
  String spotScheduleConflictPending(String day);

  /// No description provided for @spotScheduleConflictOff.
  ///
  /// In vi, this message translates to:
  /// **'{day} bạn đã đánh dấu nghỉ.'**
  String spotScheduleConflictOff(String day);

  /// No description provided for @spotScheduleConflictSpot.
  ///
  /// In vi, this message translates to:
  /// **'{day} đã có lịch tại điểm.'**
  String spotScheduleConflictSpot(String day);

  /// No description provided for @spotScheduleConflictFull.
  ///
  /// In vi, this message translates to:
  /// **'{day} studio hết chỗ.'**
  String spotScheduleConflictFull(String day);

  /// No description provided for @spotScheduleConflictHint.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ngày này để mở lịch.'**
  String get spotScheduleConflictHint;

  /// No description provided for @spotScheduleRemoveDay.
  ///
  /// In vi, this message translates to:
  /// **'{day} trùng lịch, chạm để bỏ'**
  String spotScheduleRemoveDay(String day);

  /// No description provided for @spotScheduleOffSeason.
  ///
  /// In vi, this message translates to:
  /// **'Điểm này đẹp nhất tháng {months}'**
  String spotScheduleOffSeason(String months);

  /// No description provided for @spotScheduleOpen.
  ///
  /// In vi, this message translates to:
  /// **'Mở lịch'**
  String get spotScheduleOpen;

  /// No description provided for @spotScheduleSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu thay đổi'**
  String get spotScheduleSave;

  /// No description provided for @spotScheduleSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã mở lịch tại điểm'**
  String get spotScheduleSaved;

  /// No description provided for @spotScheduleUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu lịch tại điểm'**
  String get spotScheduleUpdated;

  /// No description provided for @spotScheduleLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã có 8 lịch tại điểm đang mở. Huỷ bớt một lịch để mở lịch mới.'**
  String get spotScheduleLimit;

  /// No description provided for @spotScheduleNoDays.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ít nhất một ngày'**
  String get spotScheduleNoDays;

  /// No description provided for @spotScheduleTooMany.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 40 ngày mỗi lịch, trong 60 ngày tới'**
  String get spotScheduleTooMany;

  /// No description provided for @spotScheduleWindowInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Khung giờ từ 05:00 tới 21:00, dài 1–12 giờ'**
  String get spotScheduleWindowInvalid;

  /// No description provided for @spotScheduleNotAccepting.
  ///
  /// In vi, this message translates to:
  /// **'Bạn cần được duyệt nhận đơn trước khi mở lịch tại điểm.'**
  String get spotScheduleNotAccepting;

  /// No description provided for @spotScheduleError.
  ///
  /// In vi, this message translates to:
  /// **'Không lưu được. Thử lại.'**
  String get spotScheduleError;

  /// No description provided for @spotScheduleNoPackages.
  ///
  /// In vi, this message translates to:
  /// **'Bật ít nhất một gói chụp trước khi mở lịch tại điểm.'**
  String get spotScheduleNoPackages;

  /// No description provided for @slotOfferTitle.
  ///
  /// In vi, this message translates to:
  /// **'Gói chia suất'**
  String get slotOfferTitle;

  /// No description provided for @slotOfferDismiss.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get slotOfferDismiss;

  /// No description provided for @slotOfferScheduleLine.
  ///
  /// In vi, this message translates to:
  /// **'{spot} · {weekdays} · {start}–{end}'**
  String slotOfferScheduleLine(
    String spot,
    String weekdays,
    String start,
    String end,
  );

  /// No description provided for @slotOfferName.
  ///
  /// In vi, this message translates to:
  /// **'Tên gói'**
  String get slotOfferName;

  /// No description provided for @slotOfferPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá mỗi suất'**
  String get slotOfferPrice;

  /// No description provided for @slotOfferDelivery.
  ///
  /// In vi, this message translates to:
  /// **'Giao ảnh trong'**
  String get slotOfferDelivery;

  /// No description provided for @slotOfferDeliveryUnit.
  ///
  /// In vi, this message translates to:
  /// **'ngày'**
  String get slotOfferDeliveryUnit;

  /// No description provided for @slotOfferPhotos.
  ///
  /// In vi, this message translates to:
  /// **'Số ảnh'**
  String get slotOfferPhotos;

  /// No description provided for @slotOfferEdited.
  ///
  /// In vi, this message translates to:
  /// **'Số ảnh chỉnh'**
  String get slotOfferEdited;

  /// No description provided for @slotOfferMinutes.
  ///
  /// In vi, this message translates to:
  /// **'Thời lượng suất'**
  String get slotOfferMinutes;

  /// No description provided for @slotOfferMinutesRange.
  ///
  /// In vi, this message translates to:
  /// **'15–90 phút'**
  String get slotOfferMinutesRange;

  /// No description provided for @slotOfferGap.
  ///
  /// In vi, this message translates to:
  /// **'Nghỉ giữa suất'**
  String get slotOfferGap;

  /// No description provided for @slotOfferGapRange.
  ///
  /// In vi, this message translates to:
  /// **'0–30 phút'**
  String get slotOfferGapRange;

  /// No description provided for @slotOfferMinutesValue.
  ///
  /// In vi, this message translates to:
  /// **'{count} phút'**
  String slotOfferMinutesValue(int count);

  /// No description provided for @slotOfferLess.
  ///
  /// In vi, this message translates to:
  /// **'Bớt'**
  String get slotOfferLess;

  /// No description provided for @slotOfferMore.
  ///
  /// In vi, this message translates to:
  /// **'Thêm'**
  String get slotOfferMore;

  /// No description provided for @slotOfferPreview.
  ///
  /// In vi, this message translates to:
  /// **'{count} suất/ngày: {times}'**
  String slotOfferPreview(int count, String times);

  /// No description provided for @slotOfferNote.
  ///
  /// In vi, this message translates to:
  /// **'Gói chia suất không kèm dịch vụ đi kèm. Tối đa 2 gói mỗi lịch.'**
  String get slotOfferNote;

  /// No description provided for @slotOfferSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get slotOfferSave;

  /// No description provided for @slotOfferClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng gói'**
  String get slotOfferClose;

  /// No description provided for @slotOfferCloseTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đóng gói {name}?'**
  String slotOfferCloseTitle(String name);

  /// No description provided for @slotOfferCloseBody.
  ///
  /// In vi, this message translates to:
  /// **'Khách đã đặt vẫn giữ suất của mình.'**
  String get slotOfferCloseBody;

  /// No description provided for @slotOfferKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get slotOfferKeep;

  /// No description provided for @slotOfferLimit.
  ///
  /// In vi, this message translates to:
  /// **'Mỗi lịch tối đa 2 gói chia suất'**
  String get slotOfferLimit;

  /// No description provided for @slotOfferErrorName.
  ///
  /// In vi, this message translates to:
  /// **'Tên 3–60 ký tự'**
  String get slotOfferErrorName;

  /// No description provided for @slotOfferErrorPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá từ 10.000₫ tới 100.000.000₫'**
  String get slotOfferErrorPrice;

  /// No description provided for @slotOfferErrorFit.
  ///
  /// In vi, this message translates to:
  /// **'Khung giờ không đủ cho một suất'**
  String get slotOfferErrorFit;

  /// No description provided for @slotOfferErrorContact.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ số điện thoại, Zalo hoặc link ra khỏi tên gói'**
  String get slotOfferErrorContact;

  /// No description provided for @slotOfferErrorPhotos.
  ///
  /// In vi, this message translates to:
  /// **'Số ảnh từ 1 tới 500'**
  String get slotOfferErrorPhotos;

  /// No description provided for @slotOfferErrorEdited.
  ///
  /// In vi, this message translates to:
  /// **'Số ảnh chỉnh không quá số ảnh'**
  String get slotOfferErrorEdited;

  /// No description provided for @slotOfferErrorDelivery.
  ///
  /// In vi, this message translates to:
  /// **'Giao ảnh trong 1–30 ngày'**
  String get slotOfferErrorDelivery;

  /// No description provided for @slotOfferSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu gói chia suất'**
  String get slotOfferSaved;

  /// No description provided for @slotOfferClosed.
  ///
  /// In vi, this message translates to:
  /// **'Đã đóng gói chia suất'**
  String get slotOfferClosed;

  /// No description provided for @workSpotSchedules.
  ///
  /// In vi, this message translates to:
  /// **'Lịch tại điểm'**
  String get workSpotSchedules;

  /// No description provided for @workSpotSchedulesSub.
  ///
  /// In vi, this message translates to:
  /// **'Nhận chụp ở điểm đang hot'**
  String get workSpotSchedulesSub;

  /// No description provided for @spotSchedulePackagesInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Có gói không dùng được trong khung giờ này. Chọn lại gói.'**
  String get spotSchedulePackagesInvalid;

  /// No description provided for @spotScheduleAddOffer.
  ///
  /// In vi, this message translates to:
  /// **'Thêm gói chia suất'**
  String get spotScheduleAddOffer;

  /// No description provided for @spotNameCity.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {city}'**
  String spotNameCity(String name, String city);

  /// No description provided for @spotCitySeason.
  ///
  /// In vi, this message translates to:
  /// **'{city} · {season}'**
  String spotCitySeason(String city, String season);

  /// No description provided for @spotScheduleConflictDay.
  ///
  /// In vi, this message translates to:
  /// **'{day} ×'**
  String spotScheduleConflictDay(String day);

  /// No description provided for @workSpotSchedulesOpen.
  ///
  /// In vi, this message translates to:
  /// **'Lịch tại điểm · {count} đang mở'**
  String workSpotSchedulesOpen(int count);

  /// No description provided for @instantTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ngay'**
  String get instantTitle;

  /// No description provided for @instantGenrePortrait.
  ///
  /// In vi, this message translates to:
  /// **'Chân dung'**
  String get instantGenrePortrait;

  /// No description provided for @instantGenreCouple.
  ///
  /// In vi, this message translates to:
  /// **'Cặp đôi'**
  String get instantGenreCouple;

  /// No description provided for @instantGenreFamily.
  ///
  /// In vi, this message translates to:
  /// **'Gia đình'**
  String get instantGenreFamily;

  /// No description provided for @instantGenreEvent.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện nhỏ'**
  String get instantGenreEvent;

  /// No description provided for @instantGenreProduct.
  ///
  /// In vi, this message translates to:
  /// **'Sản phẩm'**
  String get instantGenreProduct;

  /// No description provided for @instantDurationMinutes.
  ///
  /// In vi, this message translates to:
  /// **'{n} phút'**
  String instantDurationMinutes(int n);

  /// No description provided for @instantDurationHours.
  ///
  /// In vi, this message translates to:
  /// **'{n} giờ'**
  String instantDurationHours(int n);

  /// No description provided for @instantPackageLabel.
  ///
  /// In vi, this message translates to:
  /// **'{duration} · {photos} ảnh'**
  String instantPackageLabel(String duration, int photos);

  /// No description provided for @instantStatusAssigned.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận'**
  String get instantStatusAssigned;

  /// No description provided for @instantStatusEnRoute.
  ///
  /// In vi, this message translates to:
  /// **'Đang đến'**
  String get instantStatusEnRoute;

  /// No description provided for @instantStatusArrived.
  ///
  /// In vi, this message translates to:
  /// **'Đã đến'**
  String get instantStatusArrived;

  /// No description provided for @instantStatusInProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đang chụp'**
  String get instantStatusInProgress;

  /// No description provided for @instantStatusFinished.
  ///
  /// In vi, this message translates to:
  /// **'Chờ khách xác nhận'**
  String get instantStatusFinished;

  /// No description provided for @instantErrorGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thực hiện được. Thử lại nhé.'**
  String get instantErrorGeneric;

  /// No description provided for @instantErrorNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Mất kết nối. Thử lại nhé.'**
  String get instantErrorNetwork;

  /// No description provided for @instantSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia tới trong 30–90 phút'**
  String get instantSubtitle;

  /// No description provided for @instantCardBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia tới chỗ bạn trong khoảng 30–90 phút'**
  String get instantCardBody;

  /// No description provided for @instantCardResumeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu chụp ngay đang mở'**
  String get instantCardResumeTitle;

  /// No description provided for @instantCardResumeBody.
  ///
  /// In vi, this message translates to:
  /// **'Chạm để xem tiếp'**
  String get instantCardResumeBody;

  /// No description provided for @instantFindButton.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ngay · tới trong 30–90 phút'**
  String get instantFindButton;

  /// No description provided for @instantMeetPointPin.
  ///
  /// In vi, this message translates to:
  /// **'Điểm hẹn · {name}'**
  String instantMeetPointPin(String name);

  /// No description provided for @instantMeetPointSelf.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí của bạn'**
  String get instantMeetPointSelf;

  /// No description provided for @instantMeetPointLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tên điểm hẹn'**
  String get instantMeetPointLabel;

  /// No description provided for @instantMeetPointHint.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: Cổng Trương Định, Công viên Tao Đàn'**
  String get instantMeetPointHint;

  /// No description provided for @instantMeetPointRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên điểm hẹn để nhiếp ảnh gia dễ tìm.'**
  String get instantMeetPointRequired;

  /// No description provided for @instantPhotosCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} ảnh'**
  String instantPhotosCount(int n);

  /// No description provided for @instantNoteLabel.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú cho nhiếp ảnh gia'**
  String get instantNoteLabel;

  /// No description provided for @instantNoteHint.
  ///
  /// In vi, this message translates to:
  /// **'Mình mặc áo dài trắng, chụp ở hồ…'**
  String get instantNoteHint;

  /// No description provided for @instantEscrowNote.
  ///
  /// In vi, this message translates to:
  /// **'Xem 5 người phù hợp miễn phí. Chỉ trả khi gửi lời mời; tiền được giữ an toàn và hoàn 100% nếu bạn huỷ khi chưa có người nhận.'**
  String get instantEscrowNote;

  /// No description provided for @instantSeeMatches.
  ///
  /// In vi, this message translates to:
  /// **'Xem nhiếp ảnh gia phù hợp'**
  String get instantSeeMatches;

  /// No description provided for @instantLocationTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bật vị trí để Chụp ngay'**
  String get instantLocationTitle;

  /// No description provided for @instantLocationBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia cần biết bạn đang ở đâu để tới đúng chỗ.'**
  String get instantLocationBody;

  /// No description provided for @instantLocationAllow.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép vị trí'**
  String get instantLocationAllow;

  /// No description provided for @instantBookNormally.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch thường'**
  String get instantBookNormally;

  /// No description provided for @instantOutsideArea.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ngay chưa có ở khu vực này. Bạn có thể đặt lịch thường.'**
  String get instantOutsideArea;

  /// No description provided for @instantDisabled.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ngay đang tạm dừng.'**
  String get instantDisabled;

  /// No description provided for @instantHasActive.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang có một yêu cầu chụp ngay.'**
  String get instantHasActive;

  /// No description provided for @chooseTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn người bạn thích'**
  String get chooseTitle;

  /// No description provided for @chooseSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'{genre} · {duration} · {amount}'**
  String chooseSubtitle(String genre, String duration, String amount);

  /// No description provided for @chooseCounter.
  ///
  /// In vi, this message translates to:
  /// **'{index} / {total}'**
  String chooseCounter(int index, int total);

  /// No description provided for @chooseStamp.
  ///
  /// In vi, this message translates to:
  /// **'CHỌN'**
  String get chooseStamp;

  /// No description provided for @chooseEta.
  ///
  /// In vi, this message translates to:
  /// **'đến khoảng {minutes} phút'**
  String chooseEta(int minutes);

  /// No description provided for @chooseLike.
  ///
  /// In vi, this message translates to:
  /// **'Chọn người này'**
  String get chooseLike;

  /// No description provided for @chooseSkip.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ qua'**
  String get chooseSkip;

  /// No description provided for @chooseUndo.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tác'**
  String get chooseUndo;

  /// No description provided for @choosePicked.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn {n} người'**
  String choosePicked(int n);

  /// No description provided for @chooseDone.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get chooseDone;

  /// No description provided for @chooseSummaryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Những người bạn đã chọn'**
  String get chooseSummaryTitle;

  /// No description provided for @chooseUnpick.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ chọn'**
  String get chooseUnpick;

  /// No description provided for @chooseUnpickA11y.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ chọn {name}'**
  String chooseUnpickA11y(String name);

  /// No description provided for @chooseUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'{name} vừa nhận việc khác'**
  String chooseUnavailable(String name);

  /// No description provided for @chooseInvite.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lời mời'**
  String get chooseInvite;

  /// No description provided for @choosePayAndInvite.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán {amount} và gửi lời mời'**
  String choosePayAndInvite(String amount);

  /// No description provided for @choosePayContinue.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán tiếp'**
  String get choosePayContinue;

  /// No description provided for @chooseMore.
  ///
  /// In vi, this message translates to:
  /// **'Xem 5 người khác'**
  String get chooseMore;

  /// No description provided for @chooseEscrow.
  ///
  /// In vi, this message translates to:
  /// **'Tiền được giữ an toàn và hoàn 100% nếu không có người nhận.'**
  String get chooseEscrow;

  /// No description provided for @chooseRoundEnded.
  ///
  /// In vi, this message translates to:
  /// **'Chưa ai nhận. Chọn thêm người nhé.'**
  String get chooseRoundEnded;

  /// No description provided for @chooseEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hiện chưa có nhiếp ảnh gia sẵn sàng gần bạn'**
  String get chooseEmptyTitle;

  /// No description provided for @chooseEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa phải trả gì. Thử lại sau ít phút hoặc đặt lịch thường.'**
  String get chooseEmptyBody;

  /// No description provided for @chooseEmptyRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get chooseEmptyRetry;

  /// No description provided for @choosePriceChanged.
  ///
  /// In vi, this message translates to:
  /// **'Giá vừa đổi thành {amount}. Kiểm tra lại trước khi thanh toán.'**
  String choosePriceChanged(String amount);

  /// No description provided for @doneHome.
  ///
  /// In vi, this message translates to:
  /// **'Về trang chủ'**
  String get doneHome;

  /// No description provided for @instantNotFoundTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy yêu cầu'**
  String get instantNotFoundTitle;

  /// No description provided for @instantNotFoundBody.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu này không còn hoặc không thuộc tài khoản của bạn.'**
  String get instantNotFoundBody;

  /// No description provided for @trackingCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ'**
  String get trackingCancel;

  /// S13.05 map pin of the meet point (the customer's own live position is never shown)
  ///
  /// In vi, this message translates to:
  /// **'Bạn'**
  String get trackingSelf;

  /// No description provided for @trackingPin.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {minutes} phút'**
  String trackingPin(String name, int minutes);

  /// No description provided for @trackingEta.
  ///
  /// In vi, this message translates to:
  /// **'đến trong khoảng {minutes} phút'**
  String trackingEta(int minutes);

  /// the bold part of trackingEta
  ///
  /// In vi, this message translates to:
  /// **'{minutes} phút'**
  String trackingEtaBold(int minutes);

  /// No description provided for @trackingNote.
  ///
  /// In vi, this message translates to:
  /// **'Đối chiếu ảnh đại diện khi gặp. Vị trí của {name} chỉ hiện trong lúc đang đến.'**
  String trackingNote(String name);

  /// No description provided for @trackingMessage.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn tin'**
  String get trackingMessage;

  /// No description provided for @trackingCancelFree.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ (miễn phí thêm {time})'**
  String trackingCancelFree(String time);

  /// No description provided for @trackingCancelLate.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ (hoàn 100%)'**
  String get trackingCancelLate;

  /// No description provided for @trackingStale.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ cập nhật vị trí'**
  String get trackingStale;

  /// No description provided for @trackingLate.
  ///
  /// In vi, this message translates to:
  /// **'{name} đến trễ. Bạn có thể huỷ và được hoàn 100%.'**
  String trackingLate(String name);

  /// trackingLate without the money: nothing is paid before #202
  ///
  /// In vi, this message translates to:
  /// **'{name} đến trễ. Bạn có thể huỷ yêu cầu.'**
  String trackingLateUnpaid(String name);

  /// S13.05 and S14.03: opens the meeting map S13.09
  ///
  /// In vi, this message translates to:
  /// **'Tìm nhau trên bản đồ 3D'**
  String get meetOpen;

  /// No description provided for @meetPoint.
  ///
  /// In vi, this message translates to:
  /// **'Điểm hẹn'**
  String get meetPoint;

  /// No description provided for @meetFrame.
  ///
  /// In vi, this message translates to:
  /// **'Về chỗ hai người'**
  String get meetFrame;

  /// No description provided for @meetOtherWaiting.
  ///
  /// In vi, this message translates to:
  /// **'{name} chưa chia sẻ vị trí'**
  String meetOtherWaiting(String name);

  /// No description provided for @meetOtherShares.
  ///
  /// In vi, this message translates to:
  /// **'{name} đang chia sẻ vị trí'**
  String meetOtherShares(String name);

  /// No description provided for @meetNeedYou.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ vị trí của bạn để biết hai người cách nhau bao xa.'**
  String get meetNeedYou;

  /// No description provided for @meetDistance.
  ///
  /// In vi, this message translates to:
  /// **'{name} cách bạn {distance}'**
  String meetDistance(String name, String distance);

  /// No description provided for @meetAbove.
  ///
  /// In vi, this message translates to:
  /// **'{name} ở phía trên bạn {metres} m.'**
  String meetAbove(String name, int metres);

  /// No description provided for @meetBelow.
  ///
  /// In vi, this message translates to:
  /// **'{name} ở phía dưới bạn {metres} m.'**
  String meetBelow(String name, int metres);

  /// No description provided for @meetStale.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ cập nhật vị trí'**
  String get meetStale;

  /// No description provided for @meetTogether.
  ///
  /// In vi, this message translates to:
  /// **'Hai người đang ở cạnh nhau'**
  String get meetTogether;

  /// No description provided for @meetTogetherHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhìn quanh và đối chiếu ảnh đại diện.'**
  String get meetTogetherHint;

  /// No description provided for @meetFloor.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang ở tầng nào?'**
  String get meetFloor;

  /// No description provided for @meetPrivacy.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ {name} thấy vị trí của bạn, và chỉ khi bạn mở màn này. Dừng là xoá ngay.'**
  String meetPrivacy(String name);

  /// No description provided for @meetLocationNeeded.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép dùng vị trí để hai người thấy nhau.'**
  String get meetLocationNeeded;

  /// No description provided for @meetPreciseNeeded.
  ///
  /// In vi, this message translates to:
  /// **'Bật vị trí chính xác cho ứng dụng. Vị trí gần đúng có thể lệch vài km nên không chia sẻ được.'**
  String get meetPreciseNeeded;

  /// No description provided for @meetRemoving.
  ///
  /// In vi, this message translates to:
  /// **'Đang xoá vị trí của bạn. Tới khi xoá xong, {name} vẫn có thể thấy.'**
  String meetRemoving(String name);

  /// No description provided for @meetShare.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ vị trí của tôi'**
  String get meetShare;

  /// No description provided for @meetStop.
  ///
  /// In vi, this message translates to:
  /// **'Dừng chia sẻ'**
  String get meetStop;

  /// No description provided for @meetSettings.
  ///
  /// In vi, this message translates to:
  /// **'Mở Cài đặt'**
  String get meetSettings;

  /// No description provided for @meetAvatarTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hình của bạn trên bản đồ'**
  String get meetAvatarTitle;

  /// No description provided for @meetAvatarBody.
  ///
  /// In vi, this message translates to:
  /// **'{name} cũng thấy hình này khi bạn chia sẻ vị trí.'**
  String meetAvatarBody(String name);

  /// No description provided for @meetAvatarPhoto.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh đại diện'**
  String get meetAvatarPhoto;

  /// No description provided for @meetAvatarWalk.
  ///
  /// In vi, this message translates to:
  /// **'Người đi bộ'**
  String get meetAvatarWalk;

  /// No description provided for @meetAvatarMotorbike.
  ///
  /// In vi, this message translates to:
  /// **'Xe máy'**
  String get meetAvatarMotorbike;

  /// No description provided for @meetAvatarCar.
  ///
  /// In vi, this message translates to:
  /// **'Ô tô'**
  String get meetAvatarCar;

  /// No description provided for @trackingArrived.
  ///
  /// In vi, this message translates to:
  /// **'Đã đến điểm hẹn'**
  String get trackingArrived;

  /// No description provided for @trackingArrivedBody.
  ///
  /// In vi, this message translates to:
  /// **'{name} đang chờ bạn ở {place}.'**
  String trackingArrivedBody(String name, String place);

  /// No description provided for @shootingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang chụp'**
  String get shootingTitle;

  /// No description provided for @shootingCard.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {genre} {duration}'**
  String shootingCard(String name, String genre, String duration);

  /// No description provided for @shootingMeta.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu {time} · {place}'**
  String shootingMeta(String time, String place);

  /// No description provided for @shootingStepDeliver.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thành và giao {photos} ảnh trong 48 giờ'**
  String shootingStepDeliver(int photos);

  /// No description provided for @shootingNote.
  ///
  /// In vi, this message translates to:
  /// **'Khi {name} bấm Hoàn thành, bạn xác nhận ở đây. Không xác nhận thì tự hoàn thành sau 2 giờ; có vấn đề thì báo trong 24 giờ.'**
  String shootingNote(String name);

  /// No description provided for @shootingConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận hoàn thành'**
  String get shootingConfirm;

  /// No description provided for @shootingFinishedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chờ bạn xác nhận'**
  String get shootingFinishedTitle;

  /// time is h:mm:ss, shown bold
  ///
  /// In vi, this message translates to:
  /// **'{name} đã hoàn thành buổi chụp. Tự hoàn thành sau {time} nếu bạn không xác nhận.'**
  String shootingFinishedBody(String name, String time);

  /// No description provided for @doneTitle.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp đã hoàn thành'**
  String get doneTitle;

  /// No description provided for @doneBody.
  ///
  /// In vi, this message translates to:
  /// **'{name} sẽ giao {photos} ảnh trong 48 giờ.'**
  String doneBody(String name, int photos);

  /// No description provided for @cancelInstantTitle.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ chụp ngay?'**
  String get cancelInstantTitle;

  /// No description provided for @cancelRowFree.
  ///
  /// In vi, this message translates to:
  /// **'Đang chọn, đang chờ trả lời, chưa tìm được, hoặc 2 phút đầu sau khi có người nhận'**
  String get cancelRowFree;

  /// No description provided for @cancelRowEnRoute.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia đang đến'**
  String get cancelRowEnRoute;

  /// No description provided for @cancelRowArrived.
  ///
  /// In vi, this message translates to:
  /// **'Đã đến, bạn không có mặt sau 15 phút'**
  String get cancelRowArrived;

  /// No description provided for @cancelRowNow.
  ///
  /// In vi, this message translates to:
  /// **'{row} (bây giờ)'**
  String cancelRowNow(String row);

  /// No description provided for @cancelOutcome.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn {percent}%'**
  String cancelOutcome(int percent);

  /// refund and fee are formatMoney amounts from the server's dry run, shown bold
  ///
  /// In vi, this message translates to:
  /// **'Bạn sẽ được hoàn {refund}; {fee} là phí đi lại trả cho {name}.'**
  String cancelInstantRefundFee(String refund, String fee, String name);

  /// No description provided for @cancelInstantRefundAll.
  ///
  /// In vi, this message translates to:
  /// **'Bạn sẽ được hoàn {refund}.'**
  String cancelInstantRefundAll(String refund);

  /// No description provided for @cancelInstantLate.
  ///
  /// In vi, this message translates to:
  /// **'{name} đến trễ hơn 15 phút nên bạn được hoàn đủ.'**
  String cancelInstantLate(String name);

  /// No description provided for @cancelInstantUnpaid.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa thanh toán nên không có khoản tiền nào.'**
  String get cancelInstantUnpaid;

  /// No description provided for @cancelInstantConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ và hoàn {refund}'**
  String cancelInstantConfirm(String refund);

  /// No description provided for @cancelInstantConfirmUnpaid.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ yêu cầu'**
  String get cancelInstantConfirmUnpaid;

  /// No description provided for @cancelInstantKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ yêu cầu'**
  String get cancelInstantKeep;

  /// No description provided for @cancelInstantQuoteChanged.
  ///
  /// In vi, this message translates to:
  /// **'Số tiền hoàn vừa đổi, xem lại trước khi huỷ.'**
  String get cancelInstantQuoteChanged;

  /// No description provided for @cancelledTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ yêu cầu'**
  String get cancelledTitle;

  /// method is refundToBankQr / refundToMomo / refundToZaloPay
  ///
  /// In vi, this message translates to:
  /// **'Hoàn {amount} về {method}. Tiền thường về trong vài phút.'**
  String cancelledRefund(String amount, String method);

  /// No description provided for @cancelledNoMoney.
  ///
  /// In vi, this message translates to:
  /// **'Không có khoản tiền nào.'**
  String get cancelledNoMoney;

  /// No description provided for @abandonedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã hết hạn'**
  String get abandonedTitle;

  /// No description provided for @abandonedBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa gửi lời mời trong 30 phút nên yêu cầu đã đóng.'**
  String get abandonedBody;

  /// No description provided for @noShowTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhiếp ảnh gia báo bạn không có mặt'**
  String get noShowTitle;

  /// percent is the request's refundPercent, from the server
  ///
  /// In vi, this message translates to:
  /// **'Bạn được hoàn {amount} ({percent}%).'**
  String noShowBody(String amount, int percent);

  /// No description provided for @closedNewRequest.
  ///
  /// In vi, this message translates to:
  /// **'Tạo yêu cầu mới'**
  String get closedNewRequest;

  /// No description provided for @refundToBankQr.
  ///
  /// In vi, this message translates to:
  /// **'tài khoản đã chuyển'**
  String get refundToBankQr;

  /// No description provided for @refundToMomo.
  ///
  /// In vi, this message translates to:
  /// **'MoMo'**
  String get refundToMomo;

  /// No description provided for @refundToZaloPay.
  ///
  /// In vi, this message translates to:
  /// **'ZaloPay'**
  String get refundToZaloPay;

  /// No description provided for @waitingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ trả lời'**
  String get waitingTitle;

  /// No description provided for @waitingSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi lời mời cho {n} người'**
  String waitingSent(int n);

  /// time is m:ss to the latest pending invite's expiry, shown bold
  ///
  /// In vi, this message translates to:
  /// **'Ai nhận trước sẽ tới chỗ bạn. Mỗi lời mời còn {time}.'**
  String waitingBody(String time);

  /// the ETA part of an S13.03 row's MetaLine, after the tomato percent when there are 5+ reviews
  ///
  /// In vi, this message translates to:
  /// **'khoảng {minutes} phút'**
  String waitingRowEta(int minutes);

  /// No description provided for @waitingViewing.
  ///
  /// In vi, this message translates to:
  /// **'Đang xem'**
  String get waitingViewing;

  /// No description provided for @waitingDeclined.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối'**
  String get waitingDeclined;

  /// No description provided for @waitingExpired.
  ///
  /// In vi, this message translates to:
  /// **'Hết hạn'**
  String get waitingExpired;

  /// No description provided for @waitingNotCounted.
  ///
  /// In vi, this message translates to:
  /// **'Không tính'**
  String get waitingNotCounted;

  /// No description provided for @waitingRowUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'vừa nhận việc khác'**
  String get waitingRowUnavailable;

  /// No description provided for @waitingRowSemantics.
  ///
  /// In vi, this message translates to:
  /// **'{name} đang xem lời mời'**
  String waitingRowSemantics(String name);

  /// No description provided for @waitingNote.
  ///
  /// In vi, this message translates to:
  /// **'Chưa ai nhận thì bạn chọn tiếp trong 5 người khác, không trả thêm. Tiền vẫn được giữ cho tới khi có người nhận hoặc bạn huỷ.'**
  String get waitingNote;

  /// waitingNote without the money: nothing is paid or held before #202
  ///
  /// In vi, this message translates to:
  /// **'Chưa ai nhận thì bạn chọn tiếp trong 5 người khác.'**
  String get waitingNoteUnpaid;

  /// No description provided for @waitingCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ yêu cầu'**
  String get waitingCancel;

  /// No description provided for @noMatchTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tìm được nhiếp ảnh gia'**
  String get noMatchTitle;

  /// No description provided for @noMatchBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã mời {invited} người trong {rounds} lượt; gần bạn lúc này ít người đang sẵn sàng.'**
  String noMatchBody(int invited, int rounds);

  /// method is refundToBankQr / refundToMomo / refundToZaloPay
  ///
  /// In vi, this message translates to:
  /// **'{amount} vẫn được giữ an toàn cho yêu cầu này. Huỷ yêu cầu thì hoàn đủ về {method}.'**
  String noMatchHeld(String amount, String method);

  /// No description provided for @noMatchBookNormally.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch thường với người bạn chọn'**
  String get noMatchBookNormally;

  /// No description provided for @noMatchCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ yêu cầu và hoàn {amount}'**
  String noMatchCancel(String amount);

  /// No description provided for @noMatchMore.
  ///
  /// In vi, this message translates to:
  /// **'Chọn thêm người'**
  String get noMatchMore;

  /// No description provided for @liveShutterTitle.
  ///
  /// In vi, this message translates to:
  /// **'Live Shutter'**
  String get liveShutterTitle;

  /// No description provided for @liveShutterBody.
  ///
  /// In vi, this message translates to:
  /// **'Nhận lời mời ở gần bạn. Vị trí được dùng khi bật.'**
  String get liveShutterBody;

  /// No description provided for @liveShutterCardOn.
  ///
  /// In vi, this message translates to:
  /// **'Đang bật · nhận lời mời ở gần bạn'**
  String get liveShutterCardOn;

  /// No description provided for @liveShutterCardOff.
  ///
  /// In vi, this message translates to:
  /// **'Đang tắt · bật để nhận việc chụp ngay'**
  String get liveShutterCardOff;

  /// No description provided for @liveShutterJobTitle.
  ///
  /// In vi, this message translates to:
  /// **'Việc chụp ngay · {name}'**
  String liveShutterJobTitle(String name);

  /// No description provided for @liveShutterJobMeta.
  ///
  /// In vi, this message translates to:
  /// **'{service} · {place}'**
  String liveShutterJobMeta(String service, String place);

  /// No description provided for @helpReadyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sẵn sàng hỗ trợ'**
  String get helpReadyTitle;

  /// No description provided for @helpReadyBody.
  ///
  /// In vi, this message translates to:
  /// **'Được ưu tiên mời cả việc gấp, xa hơn một chút.'**
  String get helpReadyBody;

  /// S14.01 (be#175) switch: only instant requests that meet inside the photo spot the photographer stands in.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ nhận trong điểm đang đứng'**
  String get borderOnlyTitle;

  /// No description provided for @borderOnlyBody.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ nhận khách hẹn gặp trong cùng điểm chụp.'**
  String get borderOnlyBody;

  /// No description provided for @borderOnlyAt.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang ở {spot}'**
  String borderOnlyAt(String spot);

  /// No description provided for @borderOnlyNoSpot.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang không ở trong điểm chụp nào nên sẽ không nhận được lời mời.'**
  String get borderOnlyNoSpot;

  /// No description provided for @priceListTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bảng giá gói'**
  String get priceListTitle;

  /// No description provided for @priceListAccepted.
  ///
  /// In vi, this message translates to:
  /// **'Bản {version} · đã đồng ý'**
  String priceListAccepted(int version);

  /// No description provided for @priceListNotAccepted.
  ///
  /// In vi, this message translates to:
  /// **'Bản {version} · chưa đồng ý'**
  String priceListNotAccepted(int version);

  /// No description provided for @priceListCustomerPays.
  ///
  /// In vi, this message translates to:
  /// **'Khách trả'**
  String get priceListCustomerPays;

  /// No description provided for @priceListYouGet.
  ///
  /// In vi, this message translates to:
  /// **'Bạn nhận'**
  String get priceListYouGet;

  /// No description provided for @priceListTermsNote.
  ///
  /// In vi, this message translates to:
  /// **'Giá do nền tảng đặt, giống nhau cho mọi nhiếp ảnh gia trong một lượt gợi ý. Đồng ý để bật Live Shutter.'**
  String get priceListTermsNote;

  /// No description provided for @priceListAccept.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý bảng giá'**
  String get priceListAccept;

  /// No description provided for @liveShutterNote.
  ///
  /// In vi, this message translates to:
  /// **'Không mở app trong 30 phút thì tạm ngừng nhận lời mời; mở lại app là nhận tiếp. Huỷ sau khi nhận làm giảm điểm tin cậy.'**
  String get liveShutterNote;

  /// No description provided for @liveShutterOffToday.
  ///
  /// In vi, this message translates to:
  /// **'Tắt khi xong việc hôm nay'**
  String get liveShutterOffToday;

  /// No description provided for @liveShutterLockedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa bật được Live Shutter'**
  String get liveShutterLockedTitle;

  /// No description provided for @liveShutterReasonNotAccepting.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất xác minh và hồ sơ để nhận đơn'**
  String get liveShutterReasonNotAccepting;

  /// No description provided for @liveShutterReasonPhone.
  ///
  /// In vi, this message translates to:
  /// **'Thêm số điện thoại'**
  String get liveShutterReasonPhone;

  /// No description provided for @liveShutterReasonPriceList.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý bảng giá gói'**
  String get liveShutterReasonPriceList;

  /// No description provided for @liveShutterReasonOutside.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang ở ngoài khu vực có Chụp ngay'**
  String get liveShutterReasonOutside;

  /// No description provided for @liveShutterReasonLocation.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép dùng vị trí để nhận lời mời ở gần'**
  String get liveShutterReasonLocation;

  /// No description provided for @liveShutterAddPhone.
  ///
  /// In vi, this message translates to:
  /// **'Thêm số'**
  String get liveShutterAddPhone;

  /// No description provided for @liveShutterOpenSettings.
  ///
  /// In vi, this message translates to:
  /// **'Mở cài đặt'**
  String get liveShutterOpenSettings;

  /// No description provided for @offerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời chụp ngay'**
  String get offerTitle;

  /// No description provided for @offerPendingCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} lời mời đang chờ'**
  String offerPendingCount(int n);

  /// No description provided for @offerYouGet.
  ///
  /// In vi, this message translates to:
  /// **'Bạn nhận · {genre} {duration} · {photos} ảnh'**
  String offerYouGet(String genre, String duration, int photos);

  /// distance is formatDistance, e.g. 2,1 km
  ///
  /// In vi, this message translates to:
  /// **'{distance} · khoảng {minutes} phút · địa chỉ hiện khi bạn nhận'**
  String offerDistance(String distance, int minutes);

  /// n is shown bold, so it is passed as text
  ///
  /// In vi, this message translates to:
  /// **'Khách đã chọn bạn trong {n} người. Ai nhận trước sẽ được việc.'**
  String offerChosenAmong(String n);

  /// No description provided for @offerNote.
  ///
  /// In vi, this message translates to:
  /// **'\"{note}\"'**
  String offerNote(String note);

  /// No description provided for @offerDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get offerDecline;

  /// No description provided for @offerAccept.
  ///
  /// In vi, this message translates to:
  /// **'Nhận việc'**
  String get offerAccept;

  /// No description provided for @offerAlreadyAssigned.
  ///
  /// In vi, this message translates to:
  /// **'Khách đã chọn được người khác'**
  String get offerAlreadyAssigned;

  /// No description provided for @offerExpired.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời đã hết hạn'**
  String get offerExpired;

  /// No description provided for @offerNotAccepting.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa nhận đơn được lúc này'**
  String get offerNotAccepting;

  /// No description provided for @matchTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đã match với {name}'**
  String matchTitle(String name);

  /// No description provided for @matchBodyPhotographer.
  ///
  /// In vi, this message translates to:
  /// **'{name} đang chờ ở {place}. Tiếp tục để xem đường đi.'**
  String matchBodyPhotographer(String name, String place);

  /// No description provided for @matchBodyCustomer.
  ///
  /// In vi, this message translates to:
  /// **'{name} đã nhận lời mời của bạn và đang chuẩn bị tới {place}, khoảng {minutes} phút.'**
  String matchBodyCustomer(String name, String place, int minutes);

  /// matchBodyCustomer when the request has no ETA
  ///
  /// In vi, this message translates to:
  /// **'{name} đã nhận lời mời của bạn và đang chuẩn bị tới {place}.'**
  String matchBodyCustomerNoEta(String name, String place);

  /// No description provided for @matchContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get matchContinue;

  /// No description provided for @jobTitleEnRoute.
  ///
  /// In vi, this message translates to:
  /// **'Đang đến'**
  String get jobTitleEnRoute;

  /// No description provided for @jobTitleArrived.
  ///
  /// In vi, this message translates to:
  /// **'Đã đến'**
  String get jobTitleArrived;

  /// No description provided for @jobTitleShooting.
  ///
  /// In vi, this message translates to:
  /// **'Đang chụp'**
  String get jobTitleShooting;

  /// No description provided for @jobTitleFinished.
  ///
  /// In vi, this message translates to:
  /// **'Chờ khách xác nhận'**
  String get jobTitleFinished;

  /// No description provided for @jobTitleCompleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã hoàn thành'**
  String get jobTitleCompleted;

  /// No description provided for @jobSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {genre} {duration}'**
  String jobSubtitle(String name, String genre, String duration);

  /// No description provided for @jobDirections.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ đường'**
  String get jobDirections;

  /// km is the number only, e.g. 1,4
  ///
  /// In vi, this message translates to:
  /// **'{area} · {km} km'**
  String jobDistanceLine(String area, String km);

  /// No description provided for @jobMeetPointLine.
  ///
  /// In vi, this message translates to:
  /// **'{area} · điểm hẹn'**
  String jobMeetPointLine(String area);

  /// No description provided for @jobStepAccepted.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận · {time}'**
  String jobStepAccepted(String time);

  /// No description provided for @jobStepArriveHint.
  ///
  /// In vi, this message translates to:
  /// **'Đã đến (bật khi còn cách 200 m)'**
  String get jobStepArriveHint;

  /// No description provided for @jobStepArrived.
  ///
  /// In vi, this message translates to:
  /// **'Đã đến · {time}'**
  String jobStepArrived(String time);

  /// No description provided for @jobStepShoot.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu chụp · Hoàn thành'**
  String get jobStepShoot;

  /// No description provided for @presenceWaitingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang sẵn sàng nhận việc'**
  String get presenceWaitingTitle;

  /// No description provided for @presenceWaitingBody.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí của bạn được dùng để tìm việc chụp ngay ở gần.'**
  String get presenceWaitingBody;

  /// No description provided for @presenceRouteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang đến chỗ khách'**
  String get presenceRouteTitle;

  /// Action of the ongoing notification while the position is followed.
  ///
  /// In vi, this message translates to:
  /// **'Tắt'**
  String get presenceStop;

  /// Name of the notification channel in the Android settings.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí khi sẵn sàng nhận việc'**
  String get presenceChannelName;

  /// No description provided for @presenceDisclosureTitle.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí khi tắt màn hình'**
  String get presenceDisclosureTitle;

  /// No description provided for @presenceDisclosureLocked.
  ///
  /// In vi, this message translates to:
  /// **'Khi bật Sẵn sàng, vị trí của bạn được dùng cả khi màn hình đã khoá.'**
  String get presenceDisclosureLocked;

  /// No description provided for @presenceDisclosureWhy.
  ///
  /// In vi, this message translates to:
  /// **'Để gợi ý bạn cho khách ở gần và cho khách thấy bạn đang tới.'**
  String get presenceDisclosureWhy;

  /// No description provided for @presenceDisclosureStop.
  ///
  /// In vi, this message translates to:
  /// **'Tắt Sẵn sàng là dừng ngay.'**
  String get presenceDisclosureStop;

  /// No description provided for @presenceDisclosureEnable.
  ///
  /// In vi, this message translates to:
  /// **'Bật sẵn sàng'**
  String get presenceDisclosureEnable;

  /// No description provided for @presenceDisclosureLater.
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get presenceDisclosureLater;

  /// No description provided for @presenceBatteryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Pin còn dưới 15%'**
  String get presenceBatteryTitle;

  /// No description provided for @presenceBatteryBody.
  ///
  /// In vi, this message translates to:
  /// **'Tắt Sẵn sàng nếu bạn không nhận việc nữa để tiết kiệm pin.'**
  String get presenceBatteryBody;

  /// No description provided for @presenceIdleTitle.
  ///
  /// In vi, this message translates to:
  /// **'Vẫn muốn nhận việc?'**
  String get presenceIdleTitle;

  /// No description provided for @presenceIdleBody.
  ///
  /// In vi, this message translates to:
  /// **'Mở app để tiếp tục. Sau 10 phút, trạng thái Sẵn sàng sẽ tự tắt.'**
  String get presenceIdleBody;

  /// No description provided for @jobLocationNote.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí của bạn chỉ chia sẻ với khách trong lúc đang đến. Tới nơi là dừng.'**
  String get jobLocationNote;

  /// No description provided for @jobLocationNeeded.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép dùng vị trí để chia sẻ đường đi với khách.'**
  String get jobLocationNeeded;

  /// No description provided for @jobLocationAllow.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép'**
  String get jobLocationAllow;

  /// No description provided for @jobArrive.
  ///
  /// In vi, this message translates to:
  /// **'Đã đến'**
  String get jobArrive;

  /// distance is e.g. 350 m or 1,4 km
  ///
  /// In vi, this message translates to:
  /// **'Còn cách {distance}. Tới gần hơn để bấm Đã đến.'**
  String jobArriveFar(String distance);

  /// a distance under a kilometre, rounded to 10 m
  ///
  /// In vi, this message translates to:
  /// **'{metres} m'**
  String instantDistanceMetres(int metres);

  /// No description provided for @jobArriveForceTitle.
  ///
  /// In vi, this message translates to:
  /// **'GPS chưa chính xác'**
  String get jobArriveForceTitle;

  /// No description provided for @jobArriveForceBody.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí đang lệch khoảng {meters} m. Xác nhận bạn đã tới điểm hẹn?'**
  String jobArriveForceBody(int meters);

  /// No description provided for @jobArriveForceConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận đã đến'**
  String get jobArriveForceConfirm;

  /// No description provided for @jobArriveForceKeep.
  ///
  /// In vi, this message translates to:
  /// **'Chờ GPS'**
  String get jobArriveForceKeep;

  /// No description provided for @jobStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu chụp'**
  String get jobStart;

  /// No description provided for @jobFinish.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thành'**
  String get jobFinish;

  /// No description provided for @jobShootLeft.
  ///
  /// In vi, this message translates to:
  /// **'còn lại'**
  String get jobShootLeft;

  /// No description provided for @jobShootNote.
  ///
  /// In vi, this message translates to:
  /// **'Hết giờ gói hoặc bấm Hoàn thành, khách sẽ xác nhận.'**
  String get jobShootNote;

  /// No description provided for @jobStartedLine.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu {time} · {place}'**
  String jobStartedLine(String time, String place);

  /// No description provided for @jobFinishedLine.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thành {time} · {place}'**
  String jobFinishedLine(String time, String place);

  /// No description provided for @jobWaitingBadge.
  ///
  /// In vi, this message translates to:
  /// **'Chờ khách'**
  String get jobWaitingBadge;

  /// No description provided for @jobFinishedNote.
  ///
  /// In vi, this message translates to:
  /// **'Khách xác nhận hoặc tự hoàn thành sau 2 giờ. Tiền chuyển cho bạn 24 giờ sau khi hoàn thành.'**
  String get jobFinishedNote;

  /// No description provided for @jobBackToWork.
  ///
  /// In vi, this message translates to:
  /// **'Về Công việc'**
  String get jobBackToWork;

  /// No description provided for @jobNoShow.
  ///
  /// In vi, this message translates to:
  /// **'Khách không có mặt'**
  String get jobNoShow;

  /// No description provided for @jobNoShowIn.
  ///
  /// In vi, this message translates to:
  /// **'Khách không có mặt (sau {time})'**
  String jobNoShowIn(String time);

  /// No description provided for @jobNoShowTitle.
  ///
  /// In vi, this message translates to:
  /// **'Báo khách không có mặt?'**
  String get jobNoShowTitle;

  /// No description provided for @jobNoShowBody.
  ///
  /// In vi, this message translates to:
  /// **'Khách được hoàn 50%, bạn nhận {amount}.'**
  String jobNoShowBody(String amount);

  /// No description provided for @jobNoShowConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Báo khách không có mặt'**
  String get jobNoShowConfirm;

  /// No description provided for @jobNoShowKeep.
  ///
  /// In vi, this message translates to:
  /// **'Chờ thêm'**
  String get jobNoShowKeep;

  /// No description provided for @jobCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ việc'**
  String get jobCancel;

  /// No description provided for @jobCancelledTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khách đã huỷ yêu cầu'**
  String get jobCancelledTitle;

  /// No description provided for @jobCancelledFee.
  ///
  /// In vi, this message translates to:
  /// **'Bạn nhận {amount} phí đi lại.'**
  String jobCancelledFee(String amount);

  /// No description provided for @jobCancelledNoFee.
  ///
  /// In vi, this message translates to:
  /// **'Không cần tới điểm hẹn nữa.'**
  String get jobCancelledNoFee;

  /// No description provided for @providerCancelTitle.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ việc chụp ngay?'**
  String get providerCancelTitle;

  /// No description provided for @providerCancelBody.
  ///
  /// In vi, this message translates to:
  /// **'Khách được hoàn 100%. Huỷ sau khi nhận làm giảm điểm tin cậy của bạn.'**
  String get providerCancelBody;

  /// No description provided for @providerCancelConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ việc'**
  String get providerCancelConfirm;

  /// No description provided for @providerCancelKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ việc'**
  String get providerCancelKeep;

  /// No description provided for @mapRecenter.
  ///
  /// In vi, this message translates to:
  /// **'Về vị trí của tôi'**
  String get mapRecenter;

  /// No description provided for @mapPinYou.
  ///
  /// In vi, this message translates to:
  /// **'Bạn'**
  String get mapPinYou;

  /// No description provided for @mapSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ: {pins}'**
  String mapSemantics(String pins);

  /// No description provided for @jobStatusOpen.
  ///
  /// In vi, this message translates to:
  /// **'Đang nhận báo giá'**
  String get jobStatusOpen;

  /// No description provided for @jobStatusAwarded.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn thợ'**
  String get jobStatusAwarded;

  /// No description provided for @jobStatusClosed.
  ///
  /// In vi, this message translates to:
  /// **'Đã đóng'**
  String get jobStatusClosed;

  /// No description provided for @jobStatusExpired.
  ///
  /// In vi, this message translates to:
  /// **'Hết hạn'**
  String get jobStatusExpired;

  /// No description provided for @quoteStatusPending.
  ///
  /// In vi, this message translates to:
  /// **'đang chờ khách'**
  String get quoteStatusPending;

  /// No description provided for @quoteStatusAccepted.
  ///
  /// In vi, this message translates to:
  /// **'được chọn'**
  String get quoteStatusAccepted;

  /// No description provided for @quoteStatusNotSelected.
  ///
  /// In vi, this message translates to:
  /// **'không được chọn'**
  String get quoteStatusNotSelected;

  /// No description provided for @quoteStatusDeclined.
  ///
  /// In vi, this message translates to:
  /// **'khách đã từ chối'**
  String get quoteStatusDeclined;

  /// No description provided for @quoteStatusWithdrawn.
  ///
  /// In vi, this message translates to:
  /// **'đã rút'**
  String get quoteStatusWithdrawn;

  /// No description provided for @jobLeftDays.
  ///
  /// In vi, this message translates to:
  /// **'còn {n} ngày'**
  String jobLeftDays(int n);

  /// No description provided for @jobLeftHours.
  ///
  /// In vi, this message translates to:
  /// **'còn {n} giờ'**
  String jobLeftHours(int n);

  /// No description provided for @jobBudgetRange.
  ///
  /// In vi, this message translates to:
  /// **'{min}–{max}'**
  String jobBudgetRange(String min, String max);

  /// No description provided for @jobOpenBudget.
  ///
  /// In vi, this message translates to:
  /// **'Để thợ báo giá'**
  String get jobOpenBudget;

  /// No description provided for @jobDurationHours.
  ///
  /// In vi, this message translates to:
  /// **'{n} giờ'**
  String jobDurationHours(int n);

  /// No description provided for @jobSpecialtyOther.
  ///
  /// In vi, this message translates to:
  /// **'Khác'**
  String get jobSpecialtyOther;

  /// No description provided for @jobErrGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Có lỗi xảy ra. Thử lại sau.'**
  String get jobErrGeneric;

  /// No description provided for @jobErrNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Mất kết nối. Thử lại khi có mạng.'**
  String get jobErrNetwork;

  /// No description provided for @jobErrNotAccepting.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ của bạn chưa nhận đơn nên chưa gửi được báo giá.'**
  String get jobErrNotAccepting;

  /// No description provided for @jobErrPhone.
  ///
  /// In vi, this message translates to:
  /// **'Thêm số điện thoại để tiếp tục.'**
  String get jobErrPhone;

  /// No description provided for @fitPill.
  ///
  /// In vi, this message translates to:
  /// **'Hợp {n}%'**
  String fitPill(int n);

  /// No description provided for @quoteInBudget.
  ///
  /// In vi, this message translates to:
  /// **'trong ngân sách'**
  String get quoteInBudget;

  /// No description provided for @quoteInBudgetRange.
  ///
  /// In vi, this message translates to:
  /// **'trong ngân sách {range}'**
  String quoteInBudgetRange(String range);

  /// No description provided for @quoteOverBudget.
  ///
  /// In vi, this message translates to:
  /// **'vượt {amount}'**
  String quoteOverBudget(String amount);

  /// No description provided for @quoteInvited.
  ///
  /// In vi, this message translates to:
  /// **'Được mời'**
  String get quoteInvited;

  /// No description provided for @quoteFree.
  ///
  /// In vi, this message translates to:
  /// **'Rảnh {date}'**
  String quoteFree(String date);

  /// No description provided for @quoteView.
  ///
  /// In vi, this message translates to:
  /// **'Xem'**
  String get quoteView;

  /// No description provided for @quoteBookmark.
  ///
  /// In vi, this message translates to:
  /// **'Lưu báo giá'**
  String get quoteBookmark;

  /// No description provided for @quoteUnbookmark.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ lưu báo giá'**
  String get quoteUnbookmark;

  /// No description provided for @quoteWithdrawnTag.
  ///
  /// In vi, this message translates to:
  /// **'Đã rút'**
  String get quoteWithdrawnTag;

  /// No description provided for @quoteEditedChip.
  ///
  /// In vi, this message translates to:
  /// **'{n} ảnh chỉnh'**
  String quoteEditedChip(int n);

  /// No description provided for @quoteDaysChip.
  ///
  /// In vi, this message translates to:
  /// **'giao {n} ngày'**
  String quoteDaysChip(int n);

  /// No description provided for @quoteRevisionsChip.
  ///
  /// In vi, this message translates to:
  /// **'sửa {n} lần'**
  String quoteRevisionsChip(int n);

  /// No description provided for @quoteTrustSessions.
  ///
  /// In vi, this message translates to:
  /// **'{n} buổi'**
  String quoteTrustSessions(int n);

  /// No description provided for @quoteTrustAwards.
  ///
  /// In vi, this message translates to:
  /// **'{n} giải'**
  String quoteTrustAwards(int n);

  /// No description provided for @jobYouInvited.
  ///
  /// In vi, this message translates to:
  /// **'Bạn được mời'**
  String get jobYouInvited;

  /// No description provided for @jobArtistOnly.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ Nhiếp ảnh gia'**
  String get jobArtistOnly;

  /// No description provided for @jobArtistLock.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ NAG báo giá được · bạn còn {k} giải đã duyệt nữa'**
  String jobArtistLock(int k);

  /// No description provided for @jobCardMeta.
  ///
  /// In vi, this message translates to:
  /// **'{n} báo giá · còn {m} ngày'**
  String jobCardMeta(int n, int m);

  /// No description provided for @jobQuotes.
  ///
  /// In vi, this message translates to:
  /// **'{n} báo giá'**
  String jobQuotes(int n);

  /// No description provided for @jobQuotesNew.
  ///
  /// In vi, this message translates to:
  /// **'{n} mới'**
  String jobQuotesNew(int n);

  /// No description provided for @jobOpenBooking.
  ///
  /// In vi, this message translates to:
  /// **'Mở buổi chụp →'**
  String get jobOpenBooking;

  /// No description provided for @jobExpiredNoPick.
  ///
  /// In vi, this message translates to:
  /// **'Hết hạn · {n} báo giá · chưa chọn ai'**
  String jobExpiredNoPick(int n);

  /// No description provided for @jobRepost.
  ///
  /// In vi, this message translates to:
  /// **'Đăng lại'**
  String get jobRepost;

  /// No description provided for @jobDistance.
  ///
  /// In vi, this message translates to:
  /// **'{km} km'**
  String jobDistance(String km);

  /// No description provided for @jobPostTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng việc'**
  String get jobPostTitle;

  /// No description provided for @jobPostStep.
  ///
  /// In vi, this message translates to:
  /// **'{n} / 2'**
  String jobPostStep(int n);

  /// No description provided for @jobPostWhat.
  ///
  /// In vi, this message translates to:
  /// **'Bạn cần chụp gì?'**
  String get jobPostWhat;

  /// No description provided for @jobPostName.
  ///
  /// In vi, this message translates to:
  /// **'Tiêu đề · bắt buộc'**
  String get jobPostName;

  /// No description provided for @jobPostNameCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} / 60'**
  String jobPostNameCount(int n);

  /// No description provided for @jobPostDesc.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả'**
  String get jobPostDesc;

  /// No description provided for @jobPostRefs.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh tham khảo · tuỳ chọn · tối đa 5'**
  String get jobPostRefs;

  /// No description provided for @jobPostAddRef.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh tham khảo'**
  String get jobPostAddRef;

  /// No description provided for @jobPostPrivacy.
  ///
  /// In vi, this message translates to:
  /// **'Đừng ghi số điện thoại hay địa chỉ cụ thể. Thợ ảnh chỉ thấy quận cho tới khi bạn chọn người.'**
  String get jobPostPrivacy;

  /// No description provided for @jobPostNext.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get jobPostNext;

  /// No description provided for @jobPostFixed.
  ///
  /// In vi, this message translates to:
  /// **'Ngày cố định'**
  String get jobPostFixed;

  /// No description provided for @jobPostFlexible.
  ///
  /// In vi, this message translates to:
  /// **'Linh hoạt'**
  String get jobPostFlexible;

  /// No description provided for @jobPostWhen.
  ///
  /// In vi, this message translates to:
  /// **'Khi nào'**
  String get jobPostWhen;

  /// No description provided for @jobPostWhenEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày giờ'**
  String get jobPostWhenEmpty;

  /// No description provided for @jobPostWhenFixedValue.
  ///
  /// In vi, this message translates to:
  /// **'{day} · {range} · {duration}'**
  String jobPostWhenFixedValue(String day, String range, String duration);

  /// No description provided for @jobPostWhenFlexValue.
  ///
  /// In vi, this message translates to:
  /// **'{from}–{to} · {duration}'**
  String jobPostWhenFlexValue(String from, String to, String duration);

  /// No description provided for @jobPostFlexFrom.
  ///
  /// In vi, this message translates to:
  /// **'Từ ngày'**
  String get jobPostFlexFrom;

  /// No description provided for @jobPostFlexTo.
  ///
  /// In vi, this message translates to:
  /// **'Đến ngày'**
  String get jobPostFlexTo;

  /// No description provided for @jobPostDuration.
  ///
  /// In vi, this message translates to:
  /// **'Thời lượng'**
  String get jobPostDuration;

  /// No description provided for @jobPostStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu'**
  String get jobPostStart;

  /// No description provided for @jobPostEnd.
  ///
  /// In vi, this message translates to:
  /// **'Kết thúc'**
  String get jobPostEnd;

  /// No description provided for @jobPostArea.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực'**
  String get jobPostArea;

  /// No description provided for @jobPostAreaEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chọn quận, thành phố'**
  String get jobPostAreaEmpty;

  /// No description provided for @jobPostAreaSub.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ cụ thể chỉ gửi cho người được chọn'**
  String get jobPostAreaSub;

  /// No description provided for @jobPostBudgetFrom.
  ///
  /// In vi, this message translates to:
  /// **'Ngân sách từ'**
  String get jobPostBudgetFrom;

  /// No description provided for @jobPostBudgetTo.
  ///
  /// In vi, this message translates to:
  /// **'Đến'**
  String get jobPostBudgetTo;

  /// No description provided for @jobPostBudgetOpen.
  ///
  /// In vi, this message translates to:
  /// **'Để thợ ảnh báo giá'**
  String get jobPostBudgetOpen;

  /// No description provided for @jobPostWants.
  ///
  /// In vi, this message translates to:
  /// **'Bàn giao mong muốn'**
  String get jobPostWants;

  /// No description provided for @jobPostWantsValue.
  ///
  /// In vi, this message translates to:
  /// **'≥ {n} ảnh chỉnh · trong {days} ngày'**
  String jobPostWantsValue(int n, int days);

  /// No description provided for @jobPostWantsEdited.
  ///
  /// In vi, this message translates to:
  /// **'Số ảnh chỉnh tối thiểu'**
  String get jobPostWantsEdited;

  /// No description provided for @jobPostWantsDays.
  ///
  /// In vi, this message translates to:
  /// **'Giao trong (ngày)'**
  String get jobPostWantsDays;

  /// No description provided for @jobPostWantsAny.
  ///
  /// In vi, this message translates to:
  /// **'Không yêu cầu'**
  String get jobPostWantsAny;

  /// No description provided for @jobPostWho.
  ///
  /// In vi, this message translates to:
  /// **'Ai được báo giá'**
  String get jobPostWho;

  /// No description provided for @jobPostWhoAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get jobPostWhoAll;

  /// No description provided for @jobPostWhoArtist.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ Nhiếp ảnh gia'**
  String get jobPostWhoArtist;

  /// No description provided for @jobPostWhoStudio.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ Studio'**
  String get jobPostWhoStudio;

  /// No description provided for @jobPostDeadline.
  ///
  /// In vi, this message translates to:
  /// **'Nhận báo giá trong'**
  String get jobPostDeadline;

  /// No description provided for @jobPostDeadlineValue.
  ///
  /// In vi, this message translates to:
  /// **'{n} ngày · tới {date}'**
  String jobPostDeadlineValue(int n, String date);

  /// No description provided for @jobPostSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Đăng việc'**
  String get jobPostSubmit;

  /// No description provided for @jobPostSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu thay đổi'**
  String get jobPostSave;

  /// No description provided for @jobPostPosted.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng · đang gợi ý cho {n} thợ ảnh phù hợp'**
  String jobPostPosted(int n);

  /// No description provided for @jobPostPostedNone.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng · thợ ảnh trong khu vực sẽ thấy việc của bạn'**
  String get jobPostPostedNone;

  /// No description provided for @jobPostSavedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu thay đổi'**
  String get jobPostSavedToast;

  /// No description provided for @jobPostSaveDraftTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lưu nháp?'**
  String get jobPostSaveDraftTitle;

  /// No description provided for @jobPostSaveDraftBody.
  ///
  /// In vi, this message translates to:
  /// **'Lần sau mở Đăng việc, bạn tiếp tục từ chỗ này.'**
  String get jobPostSaveDraftBody;

  /// No description provided for @jobPostSaveDraft.
  ///
  /// In vi, this message translates to:
  /// **'Lưu nháp'**
  String get jobPostSaveDraft;

  /// No description provided for @jobPostDiscard.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ nháp'**
  String get jobPostDiscard;

  /// No description provided for @jobPostLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang có 3 việc mở. Đóng bớt một việc để đăng tiếp.'**
  String get jobPostLimit;

  /// No description provided for @jobErrTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tiêu đề cần 10–60 ký tự'**
  String get jobErrTitle;

  /// No description provided for @jobErrContactTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ số điện thoại hoặc link khỏi tiêu đề'**
  String get jobErrContactTitle;

  /// No description provided for @jobErrContactDesc.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ số điện thoại hoặc link khỏi mô tả'**
  String get jobErrContactDesc;

  /// No description provided for @jobErrDescLength.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả tối đa 1000 ký tự'**
  String get jobErrDescLength;

  /// No description provided for @jobErrSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Ngày chụp phải sau hạn nhận báo giá'**
  String get jobErrSchedule;

  /// No description provided for @jobErrEndAfterStart.
  ///
  /// In vi, this message translates to:
  /// **'Giờ kết thúc phải sau giờ bắt đầu'**
  String get jobErrEndAfterStart;

  /// No description provided for @jobErrFlexRange.
  ///
  /// In vi, this message translates to:
  /// **'Khoảng ngày tối đa 30 ngày'**
  String get jobErrFlexRange;

  /// No description provided for @jobErrBudget.
  ///
  /// In vi, this message translates to:
  /// **'Ngân sách “đến” phải từ “từ” trở lên'**
  String get jobErrBudget;

  /// No description provided for @jobErrArea.
  ///
  /// In vi, this message translates to:
  /// **'Chọn khu vực'**
  String get jobErrArea;

  /// No description provided for @jobErrRefUpload.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được ảnh. Thử lại.'**
  String get jobErrRefUpload;

  /// No description provided for @jobsTab.
  ///
  /// In vi, this message translates to:
  /// **'Việc đăng'**
  String get jobsTab;

  /// No description provided for @jobNewPost.
  ///
  /// In vi, this message translates to:
  /// **'Đăng việc mới'**
  String get jobNewPost;

  /// No description provided for @jobEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tìm được thợ ưng ý? Đăng việc để thợ ảnh báo giá cho bạn'**
  String get jobEmptyTitle;

  /// No description provided for @jobEmptyAction.
  ///
  /// In vi, this message translates to:
  /// **'Đăng việc'**
  String get jobEmptyAction;

  /// No description provided for @jobPostedOn.
  ///
  /// In vi, this message translates to:
  /// **'Đăng {date} · còn {n} ngày nhận báo giá'**
  String jobPostedOn(String date, int n);

  /// No description provided for @jobStatQuotes.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá'**
  String get jobStatQuotes;

  /// No description provided for @jobViews.
  ///
  /// In vi, this message translates to:
  /// **'Lượt xem'**
  String get jobViews;

  /// No description provided for @jobInvitedCount.
  ///
  /// In vi, this message translates to:
  /// **'Đã mời'**
  String get jobInvitedCount;

  /// No description provided for @jobLatest.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá mới'**
  String get jobLatest;

  /// No description provided for @jobSeeAll.
  ///
  /// In vi, this message translates to:
  /// **'Xem tất cả'**
  String get jobSeeAll;

  /// No description provided for @jobInvite.
  ///
  /// In vi, this message translates to:
  /// **'Mời thợ ảnh báo giá'**
  String get jobInvite;

  /// No description provided for @jobCompare.
  ///
  /// In vi, this message translates to:
  /// **'So sánh {n} báo giá'**
  String jobCompare(int n);

  /// No description provided for @jobCompareNone.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có báo giá'**
  String get jobCompareNone;

  /// No description provided for @jobMenuEdit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa'**
  String get jobMenuEdit;

  /// No description provided for @jobExtend.
  ///
  /// In vi, this message translates to:
  /// **'Gia hạn 7 ngày'**
  String get jobExtend;

  /// No description provided for @jobClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng việc'**
  String get jobClose;

  /// No description provided for @jobCloseTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đóng việc này?'**
  String get jobCloseTitle;

  /// No description provided for @jobCloseBody.
  ///
  /// In vi, this message translates to:
  /// **'{n} thợ ảnh đã báo giá sẽ được báo là việc đã đóng.'**
  String jobCloseBody(int n);

  /// No description provided for @jobClosedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã đóng việc'**
  String get jobClosedToast;

  /// No description provided for @jobExtendedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã gia hạn tới {date}'**
  String jobExtendedToast(String date);

  /// No description provided for @jobExtendNotEligible.
  ///
  /// In vi, this message translates to:
  /// **'Việc này không gia hạn thêm được'**
  String get jobExtendNotEligible;

  /// No description provided for @jobInCheckout.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang thanh toán một báo giá của việc này.'**
  String get jobInCheckout;

  /// No description provided for @jobInviteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mời thợ ảnh báo giá'**
  String get jobInviteTitle;

  /// No description provided for @jobInviteLeft.
  ///
  /// In vi, this message translates to:
  /// **'Còn mời được {n} người'**
  String jobInviteLeft(int n);

  /// No description provided for @jobInviteSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lời mời ({n})'**
  String jobInviteSend(int n);

  /// No description provided for @jobInvitedTag.
  ///
  /// In vi, this message translates to:
  /// **'Đã mời'**
  String get jobInvitedTag;

  /// No description provided for @jobInvitedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã mời {n} thợ ảnh'**
  String jobInvitedToast(int n);

  /// No description provided for @jobInviteEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thợ ảnh phù hợp trong khu vực'**
  String get jobInviteEmpty;

  /// No description provided for @jobInviteFull.
  ///
  /// In vi, this message translates to:
  /// **'Việc này đã mời đủ 5 người'**
  String get jobInviteFull;

  /// No description provided for @findPostJob.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy? Đăng việc để thợ ảnh báo giá'**
  String get findPostJob;

  /// No description provided for @quotesTitle.
  ///
  /// In vi, this message translates to:
  /// **'{n} báo giá'**
  String quotesTitle(int n);

  /// No description provided for @quotesSortFit.
  ///
  /// In vi, this message translates to:
  /// **'Phù hợp nhất'**
  String get quotesSortFit;

  /// No description provided for @quotesSortPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá thấp'**
  String get quotesSortPrice;

  /// No description provided for @quotesSortRating.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá'**
  String get quotesSortRating;

  /// No description provided for @quotesSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu'**
  String get quotesSaved;

  /// No description provided for @quotesEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ báo giá đầu tiên'**
  String get quotesEmptyTitle;

  /// No description provided for @quotesSavedEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa lưu báo giá nào'**
  String get quotesSavedEmpty;

  /// No description provided for @quoteCounter.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá {i} / {n}'**
  String quoteCounter(int i, int n);

  /// No description provided for @quoteProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ'**
  String get quoteProfile;

  /// No description provided for @quoteM1.
  ///
  /// In vi, this message translates to:
  /// **'Sau buổi chụp'**
  String get quoteM1;

  /// No description provided for @quoteM1Sub.
  ///
  /// In vi, this message translates to:
  /// **'thả cho thợ ảnh'**
  String get quoteM1Sub;

  /// No description provided for @quoteM2.
  ///
  /// In vi, this message translates to:
  /// **'Khi bạn đồng ý ảnh + 48 giờ kiểm tra'**
  String get quoteM2;

  /// No description provided for @quoteM2Sub.
  ///
  /// In vi, this message translates to:
  /// **'hoặc tự đồng ý sau {days} ngày'**
  String quoteM2Sub(int days);

  /// No description provided for @quoteTileEdited.
  ///
  /// In vi, this message translates to:
  /// **'ảnh chỉnh'**
  String get quoteTileEdited;

  /// No description provided for @quoteTileRaw.
  ///
  /// In vi, this message translates to:
  /// **'ảnh gốc'**
  String get quoteTileRaw;

  /// No description provided for @quoteTileDays.
  ///
  /// In vi, this message translates to:
  /// **'ngày giao'**
  String get quoteTileDays;

  /// No description provided for @quoteTileRevisions.
  ///
  /// In vi, this message translates to:
  /// **'lần sửa'**
  String get quoteTileRevisions;

  /// No description provided for @quoteAlbum.
  ///
  /// In vi, this message translates to:
  /// **'Album · {name}'**
  String quoteAlbum(String name);

  /// No description provided for @quoteAlbumSub.
  ///
  /// In vi, this message translates to:
  /// **'{n} ảnh · đính kèm báo giá'**
  String quoteAlbumSub(int n);

  /// No description provided for @quoteEscrow.
  ///
  /// In vi, this message translates to:
  /// **'Bạn trả {amount} ngay, app giữ toàn bộ và chỉ chuyển cho thợ ảnh theo từng mốc.'**
  String quoteEscrow(String amount);

  /// No description provided for @quoteChoose.
  ///
  /// In vi, this message translates to:
  /// **'Chọn và thanh toán {amount}'**
  String quoteChoose(String amount);

  /// No description provided for @quoteAsk.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn tin hỏi thêm'**
  String get quoteAsk;

  /// No description provided for @quoteDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối báo giá'**
  String get quoteDecline;

  /// No description provided for @quoteDeclineTitle.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối báo giá này?'**
  String get quoteDeclineTitle;

  /// No description provided for @quoteDeclineReason.
  ///
  /// In vi, this message translates to:
  /// **'Lý do · tuỳ chọn'**
  String get quoteDeclineReason;

  /// No description provided for @quoteDeclineConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get quoteDeclineConfirm;

  /// No description provided for @quoteDeclinedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối báo giá'**
  String get quoteDeclinedToast;

  /// No description provided for @quoteUnavailableWithdrawn.
  ///
  /// In vi, this message translates to:
  /// **'Thợ ảnh đã rút báo giá này'**
  String get quoteUnavailableWithdrawn;

  /// No description provided for @quoteUnavailableClosed.
  ///
  /// In vi, this message translates to:
  /// **'Việc không còn nhận báo giá'**
  String get quoteUnavailableClosed;

  /// No description provided for @quoteDayTaken.
  ///
  /// In vi, this message translates to:
  /// **'Thợ ảnh này đã kín lịch ngày đó'**
  String get quoteDayTaken;

  /// No description provided for @quoteNotAccepting.
  ///
  /// In vi, this message translates to:
  /// **'Thợ ảnh này tạm thời chưa nhận đơn'**
  String get quoteNotAccepting;

  /// No description provided for @quotePayTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xem lại'**
  String get quotePayTitle;

  /// No description provided for @quotePayAddress.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ cụ thể · bắt buộc'**
  String get quotePayAddress;

  /// No description provided for @quotePayAddressHint.
  ///
  /// In vi, this message translates to:
  /// **'Số nhà, đường, phường'**
  String get quotePayAddressHint;

  /// No description provided for @quotePayAddressNote.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ thợ ảnh bạn chọn thấy địa chỉ này.'**
  String get quotePayAddressNote;

  /// No description provided for @quotePayNote.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú · tuỳ chọn'**
  String get quotePayNote;

  /// No description provided for @quotePayLine.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá của {name}'**
  String quotePayLine(String name);

  /// No description provided for @quotePayTotal.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán 100%'**
  String get quotePayTotal;

  /// No description provided for @quotePayPolicy.
  ///
  /// In vi, this message translates to:
  /// **'Tiền được giữ tới khi bạn nhận ảnh, chuyển cho thợ theo 2 mốc. Huỷ trước 48 giờ hoàn 100% số đã trả.'**
  String get quotePayPolicy;

  /// No description provided for @quotePayButton.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán {amount}'**
  String quotePayButton(String amount);

  /// No description provided for @quotePayErrAddress.
  ///
  /// In vi, this message translates to:
  /// **'Nhập địa chỉ cụ thể (3–120 ký tự)'**
  String get quotePayErrAddress;

  /// No description provided for @workTabToday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay'**
  String get workTabToday;

  /// No description provided for @workTabJobs.
  ///
  /// In vi, this message translates to:
  /// **'Việc đang tuyển · {n}'**
  String workTabJobs(int n);

  /// No description provided for @workTabQuotes.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá của tôi'**
  String get workTabQuotes;

  /// No description provided for @workJobsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Việc đang tuyển'**
  String get workJobsTitle;

  /// No description provided for @workQuotesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá của tôi'**
  String get workQuotesTitle;

  /// No description provided for @openJobsFit.
  ///
  /// In vi, this message translates to:
  /// **'Hợp với bạn'**
  String get openJobsFit;

  /// No description provided for @openJobsNear.
  ///
  /// In vi, this message translates to:
  /// **'Gần tôi'**
  String get openJobsNear;

  /// No description provided for @openJobsBudget.
  ///
  /// In vi, this message translates to:
  /// **'Ngân sách'**
  String get openJobsBudget;

  /// No description provided for @openJobsNeedSetupTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất hồ sơ để thấy việc đang tuyển'**
  String get openJobsNeedSetupTitle;

  /// No description provided for @openJobsNeedSetupAction.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất hồ sơ'**
  String get openJobsNeedSetupAction;

  /// No description provided for @openJobsNeedVerifyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh để nhận việc đang tuyển'**
  String get openJobsNeedVerifyTitle;

  /// No description provided for @openJobsNeedVerifyBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn vẫn đăng portfolio, tạo gói và trò chuyện. Việc đang tuyển và báo giá chỉ mở sau khi bạn xác minh: số điện thoại, phí xác minh, danh tính và quy định nhận việc.'**
  String get openJobsNeedVerifyBody;

  /// No description provided for @openJobsNeedVerifyAction.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu nhận đơn'**
  String get openJobsNeedVerifyAction;

  /// No description provided for @openJobsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có việc hợp với bạn. Thêm thể loại hoặc mở rộng khu vực.'**
  String get openJobsEmpty;

  /// No description provided for @openJobsEmptyAction.
  ///
  /// In vi, this message translates to:
  /// **'Sửa thể loại'**
  String get openJobsEmptyAction;

  /// No description provided for @myQuotesPending.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ'**
  String get myQuotesPending;

  /// No description provided for @myQuotesChosen.
  ///
  /// In vi, this message translates to:
  /// **'Được chọn'**
  String get myQuotesChosen;

  /// No description provided for @myQuotesNotChosen.
  ///
  /// In vi, this message translates to:
  /// **'Không được chọn'**
  String get myQuotesNotChosen;

  /// No description provided for @myQuotesWithdrawn.
  ///
  /// In vi, this message translates to:
  /// **'Đã rút'**
  String get myQuotesWithdrawn;

  /// No description provided for @myQuotesAuto.
  ///
  /// In vi, this message translates to:
  /// **'Tự rút · bạn đã kín lịch ngày này'**
  String get myQuotesAuto;

  /// No description provided for @myQuotesEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa gửi báo giá nào'**
  String get myQuotesEmpty;

  /// No description provided for @jobHirer.
  ///
  /// In vi, this message translates to:
  /// **'Đã thuê {n} lần'**
  String jobHirer(int n);

  /// No description provided for @jobPhoneOk.
  ///
  /// In vi, this message translates to:
  /// **'SĐT đã xác minh'**
  String get jobPhoneOk;

  /// No description provided for @jobFree.
  ///
  /// In vi, this message translates to:
  /// **'Bạn rảnh ngày này'**
  String get jobFree;

  /// No description provided for @jobBusy.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã có lịch'**
  String get jobBusy;

  /// No description provided for @jobPending.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có yêu cầu đang chờ'**
  String get jobPending;

  /// No description provided for @jobAreaLine.
  ///
  /// In vi, this message translates to:
  /// **'{area} · cách bạn {km} km'**
  String jobAreaLine(String area, String km);

  /// No description provided for @jobAreaSub.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ cụ thể gửi khi bạn được chọn'**
  String get jobAreaSub;

  /// No description provided for @jobBudgetLine.
  ///
  /// In vi, this message translates to:
  /// **'Ngân sách {range}'**
  String jobBudgetLine(String range);

  /// No description provided for @jobWantsLine.
  ///
  /// In vi, this message translates to:
  /// **'Bàn giao ≥ {n} ảnh chỉnh · trong {days} ngày'**
  String jobWantsLine(int n, int days);

  /// No description provided for @jobCompetition.
  ///
  /// In vi, this message translates to:
  /// **'{n} thợ ảnh đã báo giá · còn {m} ngày'**
  String jobCompetition(int n, int m);

  /// No description provided for @jobAsk.
  ///
  /// In vi, this message translates to:
  /// **'Hỏi khách'**
  String get jobAsk;

  /// No description provided for @jobQuote.
  ///
  /// In vi, this message translates to:
  /// **'Gửi báo giá'**
  String get jobQuote;

  /// No description provided for @jobEditQuote.
  ///
  /// In vi, this message translates to:
  /// **'Sửa báo giá'**
  String get jobEditQuote;

  /// No description provided for @jobWithdraw.
  ///
  /// In vi, this message translates to:
  /// **'Rút báo giá'**
  String get jobWithdraw;

  /// No description provided for @jobWithdrawTitle.
  ///
  /// In vi, this message translates to:
  /// **'Rút báo giá?'**
  String get jobWithdrawTitle;

  /// No description provided for @jobWithdrawBody.
  ///
  /// In vi, this message translates to:
  /// **'Khách sẽ không thấy báo giá này nữa. Bạn có thể gửi lại khi việc còn mở.'**
  String get jobWithdrawBody;

  /// No description provided for @jobWithdrawnToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã rút báo giá'**
  String get jobWithdrawnToast;

  /// No description provided for @jobMine.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá của bạn · {amount} · {status}'**
  String jobMine(String amount, String status);

  /// No description provided for @jobChosen.
  ///
  /// In vi, this message translates to:
  /// **'Khách đã chọn bạn'**
  String get jobChosen;

  /// No description provided for @jobOpenShoot.
  ///
  /// In vi, this message translates to:
  /// **'Mở buổi chụp'**
  String get jobOpenShoot;

  /// No description provided for @jobClosedNotice.
  ///
  /// In vi, this message translates to:
  /// **'Việc đã đóng'**
  String get jobClosedNotice;

  /// No description provided for @jobDayBusy.
  ///
  /// In vi, this message translates to:
  /// **'Ngày này bạn đã có lịch'**
  String get jobDayBusy;

  /// No description provided for @jobArtistLockButton.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ Nhiếp ảnh gia báo giá được'**
  String get jobArtistLockButton;

  /// No description provided for @jobNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy việc này'**
  String get jobNotFound;

  /// No description provided for @quoteSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Gửi báo giá'**
  String get quoteSheetTitle;

  /// No description provided for @quoteSheetBudget.
  ///
  /// In vi, this message translates to:
  /// **'Ngân sách khách {range}'**
  String quoteSheetBudget(String range);

  /// No description provided for @quoteBasedOn.
  ///
  /// In vi, this message translates to:
  /// **'Dựa trên gói · tuỳ chọn'**
  String get quoteBasedOn;

  /// No description provided for @quoteBasedOnNone.
  ///
  /// In vi, this message translates to:
  /// **'Không dựa trên gói'**
  String get quoteBasedOnNone;

  /// No description provided for @quoteProposal.
  ///
  /// In vi, this message translates to:
  /// **'Ngày chụp đề xuất · bắt buộc'**
  String get quoteProposal;

  /// No description provided for @quoteProposalHint.
  ///
  /// In vi, this message translates to:
  /// **'Trong khoảng {from}–{to}'**
  String quoteProposalHint(String from, String to);

  /// No description provided for @quotePrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá báo · bắt buộc'**
  String get quotePrice;

  /// No description provided for @quoteMilestones.
  ///
  /// In vi, this message translates to:
  /// **'Mốc 1 sau buổi chụp {a} · Mốc 2 khi khách duyệt ảnh {b}'**
  String quoteMilestones(String a, String b);

  /// No description provided for @quoteEditedField.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh chỉnh'**
  String get quoteEditedField;

  /// No description provided for @quoteDeliveryField.
  ///
  /// In vi, this message translates to:
  /// **'Giao trong'**
  String get quoteDeliveryField;

  /// No description provided for @quoteDeliveryValue.
  ///
  /// In vi, this message translates to:
  /// **'{n} ngày'**
  String quoteDeliveryValue(int n);

  /// No description provided for @quoteRevisionsField.
  ///
  /// In vi, this message translates to:
  /// **'Sửa'**
  String get quoteRevisionsField;

  /// No description provided for @quoteRevisionsValue.
  ///
  /// In vi, this message translates to:
  /// **'{n} lần'**
  String quoteRevisionsValue(int n);

  /// No description provided for @quoteMessage.
  ///
  /// In vi, this message translates to:
  /// **'Lời nhắn · bắt buộc'**
  String get quoteMessage;

  /// No description provided for @quoteMessageCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} / 500'**
  String quoteMessageCount(int n);

  /// No description provided for @quoteAlbumField.
  ///
  /// In vi, this message translates to:
  /// **'Album đính kèm · tuỳ chọn'**
  String get quoteAlbumField;

  /// No description provided for @quoteAlbumValue.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {n} ảnh'**
  String quoteAlbumValue(String name, int n);

  /// No description provided for @quoteAlbumNone.
  ///
  /// In vi, this message translates to:
  /// **'Không đính kèm'**
  String get quoteAlbumNone;

  /// No description provided for @quoteNote.
  ///
  /// In vi, this message translates to:
  /// **'Khách chọn và trả tiền thì buổi chụp được xác nhận luôn. Sửa hoặc rút báo giá được tới lúc đó.'**
  String get quoteNote;

  /// No description provided for @quoteSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi báo giá'**
  String get quoteSend;

  /// No description provided for @quoteSaveEdit.
  ///
  /// In vi, this message translates to:
  /// **'Lưu báo giá'**
  String get quoteSaveEdit;

  /// No description provided for @quoteSentToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi báo giá'**
  String get quoteSentToast;

  /// No description provided for @quoteSavedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu báo giá'**
  String get quoteSavedToast;

  /// No description provided for @quoteDiscardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ báo giá?'**
  String get quoteDiscardTitle;

  /// No description provided for @quoteDiscard.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ'**
  String get quoteDiscard;

  /// No description provided for @quoteKeep.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục sửa'**
  String get quoteKeep;

  /// No description provided for @quoteErrPrice.
  ///
  /// In vi, this message translates to:
  /// **'Nhập giá lớn hơn 0'**
  String get quoteErrPrice;

  /// No description provided for @quoteErrMessage.
  ///
  /// In vi, this message translates to:
  /// **'Lời nhắn cần 20–500 ký tự'**
  String get quoteErrMessage;

  /// No description provided for @quoteErrContact.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ số điện thoại hoặc link khỏi lời nhắn'**
  String get quoteErrContact;

  /// No description provided for @quoteErrLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang có 20 báo giá chờ khách. Rút bớt để gửi thêm.'**
  String get quoteErrLimit;

  /// No description provided for @quoteErrDayTaken.
  ///
  /// In vi, this message translates to:
  /// **'Ngày này bạn đã có lịch'**
  String get quoteErrDayTaken;

  /// No description provided for @quoteErrNotEligible.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa đủ điều kiện báo giá việc này'**
  String get quoteErrNotEligible;

  /// No description provided for @quoteErrClosed.
  ///
  /// In vi, this message translates to:
  /// **'Việc đã đóng, không gửi được báo giá'**
  String get quoteErrClosed;

  /// No description provided for @quoteErrInCheckout.
  ///
  /// In vi, this message translates to:
  /// **'Khách đang thanh toán báo giá này, chưa sửa hay rút được.'**
  String get quoteErrInCheckout;

  /// No description provided for @quoteErrProposal.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày trong khoảng của khách'**
  String get quoteErrProposal;

  /// No description provided for @chatKindCollab.
  ///
  /// In vi, this message translates to:
  /// **'Cộng tác'**
  String get chatKindCollab;

  /// No description provided for @recruitErrorGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thực hiện được. Thử lại sau.'**
  String get recruitErrorGeneric;

  /// No description provided for @recruitErrorRateLimited.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã dùng hết lượt hôm nay. Thử lại ngày mai.'**
  String get recruitErrorRateLimited;

  /// No description provided for @recruitErrorApplyLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang có 10 ứng tuyển chờ trả lời. Chờ studio trả lời hoặc rút bớt.'**
  String get recruitErrorApplyLimit;

  /// No description provided for @recruitErrorPostLimit.
  ///
  /// In vi, this message translates to:
  /// **'Studio đã có 3 tin mở.'**
  String get recruitErrorPostLimit;

  /// No description provided for @recruitErrorClosed.
  ///
  /// In vi, this message translates to:
  /// **'Tin đã đóng hoặc hết hạn.'**
  String get recruitErrorClosed;

  /// No description provided for @recruitErrorDuplicate.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã ứng tuyển tin này.'**
  String get recruitErrorDuplicate;

  /// No description provided for @collabErrorFull.
  ///
  /// In vi, this message translates to:
  /// **'Đã đủ số cộng tác cho phép.'**
  String get collabErrorFull;

  /// No description provided for @collabErrorCooldown.
  ///
  /// In vi, this message translates to:
  /// **'Chưa mời lại được, chờ đủ 3 ngày.'**
  String get collabErrorCooldown;

  /// No description provided for @collabErrorBusy.
  ///
  /// In vi, this message translates to:
  /// **'Còn việc được giao chưa xong.'**
  String get collabErrorBusy;

  /// No description provided for @collabErrorConflict.
  ///
  /// In vi, this message translates to:
  /// **'Thợ này đang là thành viên của studio bạn.'**
  String get collabErrorConflict;

  /// No description provided for @collabErrorDayTaken.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã có lịch trong ngày này.'**
  String get collabErrorDayTaken;

  /// No description provided for @collabPayDue.
  ///
  /// In vi, this message translates to:
  /// **'Cần trả'**
  String get collabPayDue;

  /// No description provided for @collabPayDisputed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa nhận'**
  String get collabPayDisputed;

  /// No description provided for @collabPayReported.
  ///
  /// In vi, this message translates to:
  /// **'Đã báo trả'**
  String get collabPayReported;

  /// No description provided for @collabPayReceived.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận'**
  String get collabPayReceived;

  /// No description provided for @collabMethodBank.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển khoản'**
  String get collabMethodBank;

  /// No description provided for @collabMethodCash.
  ///
  /// In vi, this message translates to:
  /// **'Tiền mặt'**
  String get collabMethodCash;

  /// No description provided for @collabMethodOther.
  ///
  /// In vi, this message translates to:
  /// **'Khác'**
  String get collabMethodOther;

  /// S27.06 CSV header (Decision 19): the seven columns, comma-separated, no commas inside a name.
  ///
  /// In vi, this message translates to:
  /// **'Ngày chụp,Dịch vụ,Cộng tác viên,Thù lao,Trạng thái,Ngày trả,Cách trả'**
  String get collabCsvHeader;

  /// No description provided for @recruitTab.
  ///
  /// In vi, this message translates to:
  /// **'Tuyển thợ'**
  String get recruitTab;

  /// No description provided for @recruitTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tuyển thợ'**
  String get recruitTitle;

  /// No description provided for @recruitStudioPostsTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Tin tuyển của studio'**
  String get recruitStudioPostsTooltip;

  /// No description provided for @recruitFilterArea.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực'**
  String get recruitFilterArea;

  /// No description provided for @recruitFilterSpecialty.
  ///
  /// In vi, this message translates to:
  /// **'Thể loại'**
  String get recruitFilterSpecialty;

  /// No description provided for @recruitFilterAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get recruitFilterAll;

  /// No description provided for @recruitKindCollaborator.
  ///
  /// In vi, this message translates to:
  /// **'Cộng tác theo việc'**
  String get recruitKindCollaborator;

  /// No description provided for @recruitKindMember.
  ///
  /// In vi, this message translates to:
  /// **'Vào studio'**
  String get recruitKindMember;

  /// No description provided for @recruitMatch.
  ///
  /// In vi, this message translates to:
  /// **'Hợp với bạn'**
  String get recruitMatch;

  /// No description provided for @recruitFeePerShoot.
  ///
  /// In vi, this message translates to:
  /// **'{amount}/buổi'**
  String recruitFeePerShoot(String amount);

  /// No description provided for @recruitFeeNegotiable.
  ///
  /// In vi, this message translates to:
  /// **'Thoả thuận'**
  String get recruitFeeNegotiable;

  /// No description provided for @recruitFrequencyOccasional.
  ///
  /// In vi, this message translates to:
  /// **'Vài buổi/tháng'**
  String get recruitFrequencyOccasional;

  /// No description provided for @recruitFrequencyWeekly.
  ///
  /// In vi, this message translates to:
  /// **'Hằng tuần'**
  String get recruitFrequencyWeekly;

  /// No description provided for @recruitFrequencySeasonal.
  ///
  /// In vi, this message translates to:
  /// **'Theo mùa'**
  String get recruitFrequencySeasonal;

  /// No description provided for @recruitFrequencyOccasionalLong.
  ///
  /// In vi, this message translates to:
  /// **'Vài buổi mỗi tháng'**
  String get recruitFrequencyOccasionalLong;

  /// No description provided for @recruitFrequencyWeeklyLong.
  ///
  /// In vi, this message translates to:
  /// **'Hằng tuần'**
  String get recruitFrequencyWeeklyLong;

  /// No description provided for @recruitFrequencySeasonalLong.
  ///
  /// In vi, this message translates to:
  /// **'Theo mùa (cưới, Tết…)'**
  String get recruitFrequencySeasonalLong;

  /// No description provided for @recruitCardFooter.
  ///
  /// In vi, this message translates to:
  /// **'{frequency} · {ago}'**
  String recruitCardFooter(String frequency, String ago);

  /// No description provided for @recruitAgoYesterday.
  ///
  /// In vi, this message translates to:
  /// **'hôm qua'**
  String get recruitAgoYesterday;

  /// No description provided for @recruitAgoWeeks.
  ///
  /// In vi, this message translates to:
  /// **'{n} tuần trước'**
  String recruitAgoWeeks(int n);

  /// No description provided for @recruitOnlyProvidersNote.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ thợ ảnh và studio thấy mục này.'**
  String get recruitOnlyProvidersNote;

  /// No description provided for @recruitEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tin tuyển nào hợp bộ lọc.'**
  String get recruitEmpty;

  /// No description provided for @recruitLoadMore.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm'**
  String get recruitLoadMore;

  /// No description provided for @recruitSpecialtiesLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thể loại'**
  String get recruitSpecialtiesLabel;

  /// No description provided for @recruitAreasLabel.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực làm việc'**
  String get recruitAreasLabel;

  /// No description provided for @recruitFrequencyLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tần suất'**
  String get recruitFrequencyLabel;

  /// No description provided for @recruitFeeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thù lao tham khảo · studio trả trực tiếp cho bạn, ngoài ứng dụng'**
  String get recruitFeeLabel;

  /// No description provided for @recruitRequirements.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu'**
  String get recruitRequirements;

  /// No description provided for @recruitStats.
  ///
  /// In vi, this message translates to:
  /// **'{count} người đã ứng tuyển · còn {days} ngày'**
  String recruitStats(int count, int days);

  /// No description provided for @recruitStudioShoots.
  ///
  /// In vi, this message translates to:
  /// **'{n} buổi chụp'**
  String recruitStudioShoots(int n);

  /// No description provided for @recruitViewStudio.
  ///
  /// In vi, this message translates to:
  /// **'Xem studio'**
  String get recruitViewStudio;

  /// No description provided for @recruitApply.
  ///
  /// In vi, this message translates to:
  /// **'Ứng tuyển'**
  String get recruitApply;

  /// No description provided for @recruitVerifyToApply.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh để ứng tuyển'**
  String get recruitVerifyToApply;

  /// No description provided for @recruitVerifyNote.
  ///
  /// In vi, this message translates to:
  /// **'Bạn cần xác minh danh tính trước khi ứng tuyển.'**
  String get recruitVerifyNote;

  /// No description provided for @recruitApplied.
  ///
  /// In vi, this message translates to:
  /// **'Đã ứng tuyển · chờ studio'**
  String get recruitApplied;

  /// No description provided for @recruitWithdraw.
  ///
  /// In vi, this message translates to:
  /// **'Rút ứng tuyển'**
  String get recruitWithdraw;

  /// No description provided for @recruitWithdrawConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Rút ứng tuyển?'**
  String get recruitWithdrawConfirmTitle;

  /// No description provided for @recruitWithdrawConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Mỗi tin chỉ ứng tuyển một lần, rút rồi không gửi lại được.'**
  String get recruitWithdrawConfirmBody;

  /// No description provided for @recruitWithdrawKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get recruitWithdrawKeep;

  /// No description provided for @recruitAlreadyMember.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang là thành viên của {studio}.'**
  String recruitAlreadyMember(String studio);

  /// No description provided for @recruitStudioViewerNote.
  ///
  /// In vi, this message translates to:
  /// **'Studio xem được tin nhưng không ứng tuyển.'**
  String get recruitStudioViewerNote;

  /// No description provided for @recruitClosedNote.
  ///
  /// In vi, this message translates to:
  /// **'Tin đã đóng hoặc hết hạn.'**
  String get recruitClosedNote;

  /// No description provided for @recruitResultAccepted.
  ///
  /// In vi, this message translates to:
  /// **'Studio đã nhận bạn'**
  String get recruitResultAccepted;

  /// No description provided for @recruitResultDeclined.
  ///
  /// In vi, this message translates to:
  /// **'Studio chưa nhận ứng tuyển này'**
  String get recruitResultDeclined;

  /// No description provided for @recruitApplyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ứng tuyển'**
  String get recruitApplyTitle;

  /// No description provided for @recruitApplySubtitle.
  ///
  /// In vi, this message translates to:
  /// **'{title} · {studio}'**
  String recruitApplySubtitle(String title, String studio);

  /// No description provided for @recruitSheetClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get recruitSheetClose;

  /// No description provided for @recruitMessageLabel.
  ///
  /// In vi, this message translates to:
  /// **'Lời nhắn cho studio'**
  String get recruitMessageLabel;

  /// No description provided for @recruitMessageHint.
  ///
  /// In vi, this message translates to:
  /// **'Giới thiệu ngắn về kinh nghiệm và thiết bị của bạn'**
  String get recruitMessageHint;

  /// No description provided for @recruitSamplesLabel.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh tiêu biểu'**
  String get recruitSamplesLabel;

  /// No description provided for @recruitSamplesHint.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tối đa 3 bài từ portfolio'**
  String get recruitSamplesHint;

  /// No description provided for @recruitSamplesCount.
  ///
  /// In vi, this message translates to:
  /// **'{n}/3'**
  String recruitSamplesCount(int n);

  /// No description provided for @recruitSamplesEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có bài nào trong portfolio.'**
  String get recruitSamplesEmpty;

  /// No description provided for @collabTermsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Điều khoản cộng tác'**
  String get collabTermsTitle;

  /// No description provided for @collabTerm1.
  ///
  /// In vi, this message translates to:
  /// **'Hợp đồng dịch vụ theo từng buổi chụp: bạn tự quyết cách làm, không có giờ làm cố định, không độc quyền.'**
  String get collabTerm1;

  /// No description provided for @collabTerm2.
  ///
  /// In vi, this message translates to:
  /// **'Thù lao do hai bên thoả thuận từng việc. Studio trả trực tiếp cho bạn ngoài ứng dụng; ứng dụng không bảo lãnh khoản này.'**
  String get collabTerm2;

  /// No description provided for @collabTerm3.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không chào trực tiếp khách mà studio giao cho bạn trong 6 tháng.'**
  String get collabTerm3;

  /// No description provided for @collabTermsAgree.
  ///
  /// In vi, this message translates to:
  /// **'Tôi đồng ý điều khoản cộng tác'**
  String get collabTermsAgree;

  /// No description provided for @recruitNoContactNote.
  ///
  /// In vi, this message translates to:
  /// **'Không ghi số điện thoại, Zalo hay link trong lời nhắn.'**
  String get recruitNoContactNote;

  /// No description provided for @recruitMemberNote.
  ///
  /// In vi, this message translates to:
  /// **'Được nhận thì bạn vào {studio} như thành viên (mỗi thợ ở một studio).'**
  String recruitMemberNote(String studio);

  /// No description provided for @recruitSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi ứng tuyển'**
  String get recruitSend;

  /// No description provided for @recruitSentToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi ứng tuyển'**
  String get recruitSentToast;

  /// No description provided for @recruitContactError.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ số điện thoại, Zalo hoặc link ra khỏi nội dung'**
  String get recruitContactError;

  /// No description provided for @recruitMessageInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Lời nhắn tối đa 400 ký tự.'**
  String get recruitMessageInvalid;

  /// No description provided for @recruitSamplesInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ chọn tối đa 3 bài trong portfolio của bạn.'**
  String get recruitSamplesInvalid;

  /// No description provided for @recruitNewTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng tin tuyển'**
  String get recruitNewTitle;

  /// No description provided for @recruitEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sửa tin tuyển'**
  String get recruitEditTitle;

  /// No description provided for @recruitOpenSlots.
  ///
  /// In vi, this message translates to:
  /// **'Còn {left}/3 tin mở'**
  String recruitOpenSlots(int left);

  /// No description provided for @recruitKindLabel.
  ///
  /// In vi, this message translates to:
  /// **'Loại tin'**
  String get recruitKindLabel;

  /// No description provided for @recruitKindCollaboratorHint.
  ///
  /// In vi, this message translates to:
  /// **'Thợ làm từng buổi, không vào studio'**
  String get recruitKindCollaboratorHint;

  /// No description provided for @recruitKindMemberLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên studio'**
  String get recruitKindMemberLabel;

  /// No description provided for @recruitKindMemberHint.
  ///
  /// In vi, this message translates to:
  /// **'Thợ vào studio của bạn'**
  String get recruitKindMemberHint;

  /// No description provided for @recruitTitleLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tiêu đề'**
  String get recruitTitleLabel;

  /// No description provided for @recruitSpecialtiesPick.
  ///
  /// In vi, this message translates to:
  /// **'Thể loại (tối đa 4)'**
  String get recruitSpecialtiesPick;

  /// No description provided for @recruitAreasPick.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực (tối đa 5)'**
  String get recruitAreasPick;

  /// No description provided for @recruitFeePick.
  ///
  /// In vi, this message translates to:
  /// **'Thù lao tham khảo'**
  String get recruitFeePick;

  /// No description provided for @recruitFeeKindPerShoot.
  ///
  /// In vi, this message translates to:
  /// **'Theo buổi'**
  String get recruitFeeKindPerShoot;

  /// No description provided for @recruitFeeKindNegotiable.
  ///
  /// In vi, this message translates to:
  /// **'Thoả thuận'**
  String get recruitFeeKindNegotiable;

  /// No description provided for @recruitFeeAmountHint.
  ///
  /// In vi, this message translates to:
  /// **'Số tiền mỗi buổi'**
  String get recruitFeeAmountHint;

  /// No description provided for @recruitFeeAmountSuffix.
  ///
  /// In vi, this message translates to:
  /// **'₫ / buổi'**
  String get recruitFeeAmountSuffix;

  /// No description provided for @recruitRequirementsHint.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị, kinh nghiệm, cách làm việc'**
  String get recruitRequirementsHint;

  /// No description provided for @recruitFormNote.
  ///
  /// In vi, this message translates to:
  /// **'Không ghi số điện thoại, Zalo hay link. Tin hiện 30 ngày, chỉ thợ ảnh và studio thấy.'**
  String get recruitFormNote;

  /// No description provided for @recruitPublish.
  ///
  /// In vi, this message translates to:
  /// **'Đăng tin'**
  String get recruitPublish;

  /// No description provided for @recruitSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu thay đổi'**
  String get recruitSave;

  /// No description provided for @recruitPostedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng tin'**
  String get recruitPostedToast;

  /// No description provided for @recruitSavedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu thay đổi'**
  String get recruitSavedToast;

  /// No description provided for @recruitTitleError.
  ///
  /// In vi, this message translates to:
  /// **'Tiêu đề 8–80 ký tự'**
  String get recruitTitleError;

  /// No description provided for @recruitSpecialtiesError.
  ///
  /// In vi, this message translates to:
  /// **'Chọn 1–4 thể loại'**
  String get recruitSpecialtiesError;

  /// No description provided for @recruitAreasError.
  ///
  /// In vi, this message translates to:
  /// **'Chọn 1–5 khu vực'**
  String get recruitAreasError;

  /// No description provided for @recruitFeeError.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số tiền mỗi buổi'**
  String get recruitFeeError;

  /// No description provided for @recruitRequirementsError.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu tối đa 600 ký tự'**
  String get recruitRequirementsError;

  /// No description provided for @recruitVerifyToPostNote.
  ///
  /// In vi, this message translates to:
  /// **'Studio cần xác minh trước khi đăng tin.'**
  String get recruitVerifyToPostNote;

  /// No description provided for @recruitStudioTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tin tuyển của studio'**
  String get recruitStudioTitle;

  /// No description provided for @recruitStudioMeta.
  ///
  /// In vi, this message translates to:
  /// **'{open}/3 tin mở · còn {left} lượt đăng/đóng hôm nay'**
  String recruitStudioMeta(int open, int left);

  /// No description provided for @recruitStatusOpen.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở'**
  String get recruitStatusOpen;

  /// No description provided for @recruitStatusClosed.
  ///
  /// In vi, this message translates to:
  /// **'Đã đóng'**
  String get recruitStatusClosed;

  /// No description provided for @recruitStatusExpired.
  ///
  /// In vi, this message translates to:
  /// **'Hết hạn'**
  String get recruitStatusExpired;

  /// No description provided for @recruitPostMeta.
  ///
  /// In vi, this message translates to:
  /// **'{count} ứng viên · còn {days} ngày'**
  String recruitPostMeta(int count, int days);

  /// No description provided for @recruitPostMetaEnded.
  ///
  /// In vi, this message translates to:
  /// **'{count} ứng viên'**
  String recruitPostMetaEnded(int count);

  /// No description provided for @recruitEdit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa'**
  String get recruitEdit;

  /// No description provided for @recruitRenew.
  ///
  /// In vi, this message translates to:
  /// **'Gia hạn 30 ngày'**
  String get recruitRenew;

  /// No description provided for @recruitRenewedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã gia hạn tới {date}'**
  String recruitRenewedToast(String date);

  /// No description provided for @recruitClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng tin'**
  String get recruitClose;

  /// No description provided for @recruitCloseConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đóng tin này?'**
  String get recruitCloseConfirmTitle;

  /// No description provided for @recruitCloseConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Ứng viên đang chờ được báo là chưa được nhận.'**
  String get recruitCloseConfirmBody;

  /// No description provided for @recruitCloseKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ tin'**
  String get recruitCloseKeep;

  /// No description provided for @recruitApplicantsHeader.
  ///
  /// In vi, this message translates to:
  /// **'Ứng viên · {title}'**
  String recruitApplicantsHeader(String title);

  /// No description provided for @recruitApplicantsPending.
  ///
  /// In vi, this message translates to:
  /// **'{n} chờ trả lời'**
  String recruitApplicantsPending(int n);

  /// No description provided for @recruitAccept.
  ///
  /// In vi, this message translates to:
  /// **'Nhận'**
  String get recruitAccept;

  /// No description provided for @recruitDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get recruitDecline;

  /// No description provided for @recruitAcceptedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận {name}'**
  String recruitAcceptedToast(String name);

  /// No description provided for @recruitDeclineConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối {name}?'**
  String recruitDeclineConfirmTitle(String name);

  /// No description provided for @recruitDeclineConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'{name} được báo là studio chưa nhận ứng tuyển này.'**
  String recruitDeclineConfirmBody(String name);

  /// No description provided for @recruitDeclineKeep.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get recruitDeclineKeep;

  /// No description provided for @recruitNewPost.
  ///
  /// In vi, this message translates to:
  /// **'Đăng tin mới'**
  String get recruitNewPost;

  /// No description provided for @recruitFull.
  ///
  /// In vi, this message translates to:
  /// **'Đã đủ 3 tin mở'**
  String get recruitFull;

  /// No description provided for @recruitVerifyToPost.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh để đăng tin'**
  String get recruitVerifyToPost;

  /// No description provided for @recruitBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Bạn tạm không đăng tin và mời cộng tác viên tới {date} vì chưa trả thù lao cho cộng tác viên.'**
  String recruitBlocked(String date);

  /// No description provided for @recruitNoApplicants.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ai ứng tuyển.'**
  String get recruitNoApplicants;

  /// No description provided for @recruitNoPosts.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tin tuyển. Đăng tin để thợ ảnh khu vực của bạn thấy.'**
  String get recruitNoPosts;

  /// No description provided for @recruitAcceptConflict.
  ///
  /// In vi, this message translates to:
  /// **'{name} đang ở studio khác hoặc đang cộng tác với studio bạn.'**
  String recruitAcceptConflict(String name);

  /// No description provided for @recruitAcceptCooldown.
  ///
  /// In vi, this message translates to:
  /// **'{name} mới rời studio, chưa vào được studio mới.'**
  String recruitAcceptCooldown(String name);

  /// No description provided for @recruitAcceptStudioFull.
  ///
  /// In vi, this message translates to:
  /// **'Studio đã đủ thành viên.'**
  String get recruitAcceptStudioFull;

  /// No description provided for @recruitAcceptCollabFull.
  ///
  /// In vi, this message translates to:
  /// **'Đã đủ số cộng tác viên.'**
  String get recruitAcceptCollabFull;

  /// No description provided for @recruitAcceptNotAccepting.
  ///
  /// In vi, this message translates to:
  /// **'{name} hiện chưa nhận đơn được.'**
  String recruitAcceptNotAccepting(String name);

  /// No description provided for @profileRecruiting.
  ///
  /// In vi, this message translates to:
  /// **'Đang tuyển · {n} tin'**
  String profileRecruiting(int n);

  /// No description provided for @collabTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cộng tác'**
  String get collabTitle;

  /// No description provided for @collabStudioMeta.
  ///
  /// In vi, this message translates to:
  /// **'{active}/{max} cộng tác viên · còn {left} thao tác hôm nay'**
  String collabStudioMeta(int active, int max, int left);

  /// No description provided for @collabRowMeta.
  ///
  /// In vi, this message translates to:
  /// **'{jobs} việc đang giao · gợi ý {fee}/buổi'**
  String collabRowMeta(int jobs, String fee);

  /// No description provided for @collabRowMetaNoFee.
  ///
  /// In vi, this message translates to:
  /// **'{jobs} việc đang giao'**
  String collabRowMetaNoFee(int jobs);

  /// No description provided for @collabRowOptions.
  ///
  /// In vi, this message translates to:
  /// **'Tuỳ chọn cho {name}'**
  String collabRowOptions(String name);

  /// No description provided for @collabMenuMessage.
  ///
  /// In vi, this message translates to:
  /// **'Nhắn tin'**
  String get collabMenuMessage;

  /// No description provided for @collabMenuFee.
  ///
  /// In vi, this message translates to:
  /// **'Sửa thù lao gợi ý'**
  String get collabMenuFee;

  /// No description provided for @collabMenuEnd.
  ///
  /// In vi, this message translates to:
  /// **'Kết thúc cộng tác'**
  String get collabMenuEnd;

  /// No description provided for @collabEndConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Kết thúc cộng tác với {name}?'**
  String collabEndConfirmTitle(String name);

  /// No description provided for @collabEndConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Mời lại được sau 3 ngày.'**
  String get collabEndConfirmBody;

  /// No description provided for @collabEndBusy.
  ///
  /// In vi, this message translates to:
  /// **'Còn {n} việc được giao chưa xong.'**
  String collabEndBusy(int n);

  /// No description provided for @collabKeep.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get collabKeep;

  /// No description provided for @collabPayDueHeader.
  ///
  /// In vi, this message translates to:
  /// **'Thù lao cần trả'**
  String get collabPayDueHeader;

  /// No description provided for @collabMarkPaid.
  ///
  /// In vi, this message translates to:
  /// **'Đã trả'**
  String get collabMarkPaid;

  /// No description provided for @collabPendingHeader.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ'**
  String get collabPendingHeader;

  /// No description provided for @collabInviteSent.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời đã gửi · hết hạn sau {days} ngày'**
  String collabInviteSent(int days);

  /// No description provided for @collabCancelInvite.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ'**
  String get collabCancelInvite;

  /// No description provided for @collabTaxNote.
  ///
  /// In vi, this message translates to:
  /// **'Khoản từ 5.000.000đ/lần có thể phải khấu trừ thuế TNCN 10%; hãy hỏi kế toán.'**
  String get collabTaxNote;

  /// No description provided for @collabTaxDismiss.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn lưu ý thuế'**
  String get collabTaxDismiss;

  /// No description provided for @collabExportCsv.
  ///
  /// In vi, this message translates to:
  /// **'Sao chép bảng kê tháng {month} (CSV)'**
  String collabExportCsv(int month);

  /// No description provided for @collabExportDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã sao chép bảng kê tháng {month}. Dán vào bảng tính để xem.'**
  String collabExportDone(int month);

  /// No description provided for @collabExportEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Tháng {month} chưa có khoản thù lao nào.'**
  String collabExportEmpty(int month);

  /// No description provided for @collabInvite.
  ///
  /// In vi, this message translates to:
  /// **'Mời cộng tác viên'**
  String get collabInvite;

  /// No description provided for @collabStudioEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có cộng tác viên. Mời thợ hoặc đăng tin tuyển ở Tin tuyển.'**
  String get collabStudioEmpty;

  /// No description provided for @collabPaidSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đã trả thù lao'**
  String get collabPaidSheetTitle;

  /// No description provided for @collabPaidDate.
  ///
  /// In vi, this message translates to:
  /// **'Ngày trả'**
  String get collabPaidDate;

  /// No description provided for @collabPaidToday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay'**
  String get collabPaidToday;

  /// No description provided for @collabPaidYesterday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm qua'**
  String get collabPaidYesterday;

  /// No description provided for @collabPaidOtherDay.
  ///
  /// In vi, this message translates to:
  /// **'Ngày khác'**
  String get collabPaidOtherDay;

  /// No description provided for @collabPaidMethod.
  ///
  /// In vi, this message translates to:
  /// **'Cách trả'**
  String get collabPaidMethod;

  /// No description provided for @collabPaidConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận đã trả'**
  String get collabPaidConfirm;

  /// No description provided for @collabFeeSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thù lao gợi ý'**
  String get collabFeeSheetTitle;

  /// No description provided for @collabFeeHint.
  ///
  /// In vi, this message translates to:
  /// **'Gợi ý sẵn khi giao việc cho {name}'**
  String collabFeeHint(String name);

  /// No description provided for @collabFeeInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Từ 1.000₫ tới 100.000.000₫, bội số của 1.000₫'**
  String get collabFeeInvalid;

  /// No description provided for @collabFeeSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get collabFeeSave;

  /// No description provided for @collabFeeSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu thù lao gợi ý'**
  String get collabFeeSaved;

  /// No description provided for @collabInviteSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm thợ theo tên'**
  String get collabInviteSearch;

  /// No description provided for @collabInviteRowMember.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên của studio bạn'**
  String get collabInviteRowMember;

  /// S26.02-collab: the studio already sent this photographer an S26 member invite that is still pending, so no collaborator invite.
  ///
  /// In vi, this message translates to:
  /// **'Đã mời làm thành viên'**
  String get collabInviteRowMemberInvited;

  /// No description provided for @collabInviteRowActive.
  ///
  /// In vi, this message translates to:
  /// **'Đang cộng tác'**
  String get collabInviteRowActive;

  /// No description provided for @collabInviteRowUnverified.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xác minh'**
  String get collabInviteRowUnverified;

  /// No description provided for @collabInviteRowCooldown.
  ///
  /// In vi, this message translates to:
  /// **'Mời lại được từ {date}'**
  String collabInviteRowCooldown(String date);

  /// No description provided for @collabInviteFooter.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời hết hạn sau 7 ngày · tối đa 5 lời mời chờ'**
  String get collabInviteFooter;

  /// No description provided for @collabInviteAction.
  ///
  /// In vi, this message translates to:
  /// **'Mời'**
  String get collabInviteAction;

  /// No description provided for @collabOffersHeader.
  ///
  /// In vi, this message translates to:
  /// **'Việc chờ nhận'**
  String get collabOffersHeader;

  /// No description provided for @collabOfferLeft.
  ///
  /// In vi, this message translates to:
  /// **'Còn {time}'**
  String collabOfferLeft(String time);

  /// No description provided for @collabLeftHoursMinutes.
  ///
  /// In vi, this message translates to:
  /// **'{h} giờ {m} phút'**
  String collabLeftHoursMinutes(int h, int m);

  /// No description provided for @collabStudiosHeader.
  ///
  /// In vi, this message translates to:
  /// **'Studio cộng tác'**
  String get collabStudiosHeader;

  /// No description provided for @collabStudiosCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} / tối đa 5'**
  String collabStudiosCount(int n);

  /// No description provided for @collabStudioRowMeta.
  ///
  /// In vi, this message translates to:
  /// **'Từ {month} · {jobs} việc đang giao'**
  String collabStudioRowMeta(String month, int jobs);

  /// No description provided for @collabInvitesHeader.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời'**
  String get collabInvitesHeader;

  /// No description provided for @collabInviteRowMeta.
  ///
  /// In vi, this message translates to:
  /// **'Mời cộng tác · hết hạn sau {days} ngày'**
  String collabInviteRowMeta(int days);

  /// No description provided for @collabAcceptInvite.
  ///
  /// In vi, this message translates to:
  /// **'Xem & nhận'**
  String get collabAcceptInvite;

  /// No description provided for @collabDeclineInvite.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get collabDeclineInvite;

  /// No description provided for @collabAcceptSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cộng tác với {studio}'**
  String collabAcceptSheetTitle(String studio);

  /// No description provided for @collabAcceptSheetConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Nhận lời cộng tác'**
  String get collabAcceptSheetConfirm;

  /// No description provided for @collabAcceptedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận lời cộng tác với {studio}'**
  String collabAcceptedToast(String studio);

  /// No description provided for @collabInviteDeclinedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối lời mời của {studio}'**
  String collabInviteDeclinedToast(String studio);

  /// No description provided for @collabPayHeader.
  ///
  /// In vi, this message translates to:
  /// **'Thù lao'**
  String get collabPayHeader;

  /// No description provided for @collabPayReportedMeta.
  ///
  /// In vi, this message translates to:
  /// **'Studio báo đã trả {date} ({method})'**
  String collabPayReportedMeta(String date, String method);

  /// No description provided for @collabConfirmReceived.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận'**
  String get collabConfirmReceived;

  /// No description provided for @collabReportNotReceived.
  ///
  /// In vi, this message translates to:
  /// **'Chưa nhận'**
  String get collabReportNotReceived;

  /// No description provided for @collabNotReceivedConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Báo chưa nhận thù lao?'**
  String get collabNotReceivedConfirmTitle;

  /// No description provided for @collabNotReceivedConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Studio và bộ phận hỗ trợ được báo. Ứng dụng không bảo lãnh khoản này.'**
  String get collabNotReceivedConfirmBody;

  /// No description provided for @collabEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có studio cộng tác. Xem tin ở Công việc → Tuyển thợ.'**
  String get collabEmpty;

  /// No description provided for @collabOfferTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhận việc cộng tác'**
  String get collabOfferTitle;

  /// No description provided for @collabOfferStudioNote.
  ///
  /// In vi, this message translates to:
  /// **'Studio chịu trách nhiệm với khách và lo bàn giao ảnh'**
  String get collabOfferStudioNote;

  /// No description provided for @collabOfferFeeNote.
  ///
  /// In vi, this message translates to:
  /// **'Thù lao · studio trả trực tiếp cho bạn sau buổi chụp'**
  String get collabOfferFeeNote;

  /// No description provided for @collabOfferDeadline.
  ///
  /// In vi, this message translates to:
  /// **'Trả lời trước {time} (còn {left})'**
  String collabOfferDeadline(String time, String left);

  /// No description provided for @collabOfferTimeToday.
  ///
  /// In vi, this message translates to:
  /// **'{time} hôm nay'**
  String collabOfferTimeToday(String time);

  /// No description provided for @collabOfferDeadlineNote.
  ///
  /// In vi, this message translates to:
  /// **'Không trả lời coi như từ chối'**
  String get collabOfferDeadlineNote;

  /// No description provided for @collabOfferLockNote.
  ///
  /// In vi, this message translates to:
  /// **'Nhận việc thì khung giờ này bị khoá trên lịch của bạn và bạn vào hội thoại với khách.'**
  String get collabOfferLockNote;

  /// No description provided for @collabOfferAccept.
  ///
  /// In vi, this message translates to:
  /// **'Nhận việc'**
  String get collabOfferAccept;

  /// No description provided for @collabOfferDecline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get collabOfferDecline;

  /// No description provided for @collabOfferAcceptedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận việc'**
  String get collabOfferAcceptedToast;

  /// No description provided for @collabOfferDeclinedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối, studio được báo'**
  String get collabOfferDeclinedToast;

  /// No description provided for @collabOfferExpired.
  ///
  /// In vi, this message translates to:
  /// **'Việc này đã hết hạn trả lời'**
  String get collabOfferExpired;

  /// No description provided for @collabOfferGone.
  ///
  /// In vi, this message translates to:
  /// **'Việc này không còn chờ bạn nhận.'**
  String get collabOfferGone;

  /// No description provided for @assignGroupMembers.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên'**
  String get assignGroupMembers;

  /// No description provided for @assignGroupCollaborators.
  ///
  /// In vi, this message translates to:
  /// **'Cộng tác viên'**
  String get assignGroupCollaborators;

  /// No description provided for @assignFeeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Thù lao'**
  String get assignFeeLabel;

  /// No description provided for @assignFeeRequired.
  ///
  /// In vi, this message translates to:
  /// **'Nhập thù lao cho cộng tác viên'**
  String get assignFeeRequired;

  /// S26.04-collab: assignBooking refused deadline_passed for a collaborator offer (under 15 minutes left, Decision 13).
  ///
  /// In vi, this message translates to:
  /// **'Không còn đủ thời gian để cộng tác viên nhận. Giao cho thành viên.'**
  String get assignCollabErrDeadline;

  /// S26.04-collab: assignBooking refused blocked (the studio and the collaborator blocked each other).
  ///
  /// In vi, this message translates to:
  /// **'Không giao việc được: hai bên đã chặn nhau.'**
  String get assignCollabErrBlocked;

  /// S26.04-collab: assignBooking refused not_found (the collaboration ended).
  ///
  /// In vi, this message translates to:
  /// **'Cộng tác với {name} đã kết thúc.'**
  String assignCollabErrEnded(String name);

  /// No description provided for @assignCollabNote.
  ///
  /// In vi, this message translates to:
  /// **'{name} có 6 giờ để nhận việc; khách chỉ thấy thợ khi {name} đã nhận.'**
  String assignCollabNote(String name);

  /// No description provided for @assignSendTo.
  ///
  /// In vi, this message translates to:
  /// **'Gửi việc cho {name}'**
  String assignSendTo(String name);

  /// No description provided for @assignOfferPending.
  ///
  /// In vi, this message translates to:
  /// **'Chờ {name} nhận · còn {left}'**
  String assignOfferPending(String name, String left);

  /// No description provided for @assignOfferDeclined.
  ///
  /// In vi, this message translates to:
  /// **'{name} đã từ chối. Giao người khác trước {deadline}.'**
  String assignOfferDeclined(String name, String deadline);

  /// No description provided for @assigneeCollabLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cộng tác với {studio}'**
  String assigneeCollabLabel(String studio);

  /// No description provided for @workCollabLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cộng tác · {studio}'**
  String workCollabLabel(String studio);

  /// No description provided for @settingsCollab.
  ///
  /// In vi, this message translates to:
  /// **'Cộng tác'**
  String get settingsCollab;

  /// No description provided for @settingsCollabProviderMeta.
  ///
  /// In vi, this message translates to:
  /// **'{studios} studio · {offers} việc chờ nhận'**
  String settingsCollabProviderMeta(int studios, int offers);

  /// No description provided for @settingsCollabStudioMeta.
  ///
  /// In vi, this message translates to:
  /// **'{n} cộng tác viên'**
  String settingsCollabStudioMeta(int n);

  /// No description provided for @settingsRecruit.
  ///
  /// In vi, this message translates to:
  /// **'Tin tuyển'**
  String get settingsRecruit;

  /// No description provided for @settingsRecruitMeta.
  ///
  /// In vi, this message translates to:
  /// **'{n}/3 tin mở'**
  String settingsRecruitMeta(int n);

  /// No description provided for @collabOfferAcceptedState.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã nhận việc này.'**
  String get collabOfferAcceptedState;

  /// No description provided for @collabDeclineConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối việc này?'**
  String get collabDeclineConfirmTitle;

  /// No description provided for @collabDeclineConfirmBody.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối không bị tính là vi phạm. Studio được báo để giao người khác.'**
  String get collabDeclineConfirmBody;

  /// S22.04 (mock): sheet title.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản nhận hoàn'**
  String get refundAccountTitle;

  /// No description provided for @refundAccountYouGet.
  ///
  /// In vi, this message translates to:
  /// **'Bạn được hoàn'**
  String get refundAccountYouGet;

  /// No description provided for @refundAccountToPayer.
  ///
  /// In vi, this message translates to:
  /// **'Tiền hoàn về tài khoản đã chuyển:'**
  String get refundAccountToPayer;

  /// No description provided for @refundAccountConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn về tài khoản này'**
  String get refundAccountConfirm;

  /// No description provided for @refundAccountOther.
  ///
  /// In vi, this message translates to:
  /// **'Dùng tài khoản khác'**
  String get refundAccountOther;

  /// No description provided for @refundAccountWalletNote.
  ///
  /// In vi, this message translates to:
  /// **'Ví MoMo/ZaloPay: hoàn về ví, không cần chọn.'**
  String get refundAccountWalletNote;

  /// No description provided for @refundAccountAutoNote.
  ///
  /// In vi, this message translates to:
  /// **'Không chọn thì sau 24 giờ tiền tự hoàn về tài khoản đã chuyển.'**
  String get refundAccountAutoNote;

  /// No description provided for @refundAccountNoPayer.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thông tin tài khoản đã chuyển. Nhập tài khoản để nhận tiền hoàn.'**
  String get refundAccountNoPayer;

  /// No description provided for @refundAccountBank.
  ///
  /// In vi, this message translates to:
  /// **'Ngân hàng'**
  String get refundAccountBank;

  /// No description provided for @refundAccountNumber.
  ///
  /// In vi, this message translates to:
  /// **'Số tài khoản'**
  String get refundAccountNumber;

  /// No description provided for @refundAccountLookup.
  ///
  /// In vi, this message translates to:
  /// **'Tra tên chủ tài khoản'**
  String get refundAccountLookup;

  /// No description provided for @refundAccountLookupNote.
  ///
  /// In vi, this message translates to:
  /// **'Tên chủ tài khoản do ngân hàng trả về, bạn không cần gõ.'**
  String get refundAccountLookupNote;

  /// No description provided for @refundAccountEncrypted.
  ///
  /// In vi, this message translates to:
  /// **'Số tài khoản được mã hoá, chỉ hiện 4 số cuối.'**
  String get refundAccountEncrypted;

  /// No description provided for @refundAccountNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy tài khoản này. Kiểm tra lại ngân hàng và số tài khoản.'**
  String get refundAccountNotFound;

  /// No description provided for @refundAccountUnsupported.
  ///
  /// In vi, this message translates to:
  /// **'Ngân hàng này chưa tra được tên chủ tài khoản. Chọn ngân hàng khác hoặc hoàn về tài khoản đã chuyển.'**
  String get refundAccountUnsupported;

  /// S22.04: the 21st holder-name lookup of the day for this refund (limit_exceeded).
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã tra quá nhiều lần hôm nay. Thử lại vào ngày mai.'**
  String get refundAccountLookupLimit;

  /// No description provided for @refundAccountLookupError.
  ///
  /// In vi, this message translates to:
  /// **'Không tra được tên. Thử lại.'**
  String get refundAccountLookupError;

  /// S22.04: the server's stored candidate is not the account on screen (conflict while the refund still waits).
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản vừa thay đổi. Tra tên lại rồi xác nhận.'**
  String get refundAccountLookupStale;

  /// S22.04 other-account form: text link back to the paying account card.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn về tài khoản đã chuyển'**
  String get refundAccountBackToPayer;

  /// S22.04: the refund already left (24-hour default or another choice); destination is the S22.01 row's label, e.g. Vietcombank •••• 6789.
  ///
  /// In vi, this message translates to:
  /// **'Tiền hoàn đã được gửi về {destination} trước khi bạn chọn.'**
  String refundAccountWentTo(String destination);

  /// No description provided for @refundAccountSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi yêu cầu hoàn tiền'**
  String get refundAccountSent;

  /// S22.04: the refund no longer waits (24-hour default or staff) when the customer confirms; the real destination is on S22.01.
  ///
  /// In vi, this message translates to:
  /// **'Tiền hoàn đã được gửi đi trước khi bạn chọn. Xem nơi nhận ở Lịch sử thanh toán.'**
  String get refundAccountAlreadySent;

  /// No description provided for @refundAccountFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được, thử lại sau.'**
  String get refundAccountFailed;

  /// No description provided for @refundAccountLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa mở được tài khoản nhận hoàn, thử lại sau.'**
  String get refundAccountLoadError;

  /// No description provided for @refundAccountClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get refundAccountClose;

  /// No description provided for @payChooseRefundAccount.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tài khoản nhận hoàn'**
  String get payChooseRefundAccount;

  /// S05.02-refund (mock): the refund waiting for the customer's account.
  ///
  /// In vi, this message translates to:
  /// **'Bạn được hoàn {amount}'**
  String detailRefundAccountTitle(String amount);

  /// No description provided for @detailRefundAccountBody.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tài khoản để nhận tiền hoàn.'**
  String get detailRefundAccountBody;

  /// S30 (#223): booking status after the photographer scanned the customer's pass (BookingStatus.shooting).
  ///
  /// In vi, this message translates to:
  /// **'Đang chụp'**
  String get statusShooting;

  /// S30 (#223): the event type of an organizer's entry tickets (EventType.entry); never offered in S11.01 filters or S12.01.
  ///
  /// In vi, this message translates to:
  /// **'Vé vào cửa'**
  String get eventTypeEntry;

  /// S30 (#223) S30.01 app bar title.
  ///
  /// In vi, this message translates to:
  /// **'Tổ chức sự kiện'**
  String get s3001_title;

  /// S30 (#223) S30.01 headline.
  ///
  /// In vi, this message translates to:
  /// **'Bán vé và quản lý địa điểm'**
  String get s3001_headline;

  /// S30 (#223) S30.01 line under the headline (mock).
  ///
  /// In vi, this message translates to:
  /// **'Dành cho địa điểm, câu lạc bộ, ban tổ chức. Thợ ảnh vẫn tạo sự kiện bằng tài khoản thợ như cũ.'**
  String get s3001_intro;

  /// S30 (#223) S30.01 avatar picker label.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh đại diện'**
  String get s3001_avatar;

  /// S30 (#223) S30.01 name field (counter 60).
  ///
  /// In vi, this message translates to:
  /// **'Tên tổ chức'**
  String get s3001_name;

  /// S30 (#223) S30.01 bio field (≤ 300).
  ///
  /// In vi, this message translates to:
  /// **'Giới thiệu'**
  String get s3001_bio;

  /// S30 (#223) S30.01 row when the phone is verified.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại đã xác minh'**
  String get s3001_phoneVerified;

  /// S30 (#223) S30.01 masked phone, e.g. 0912 ••• 678.
  ///
  /// In vi, this message translates to:
  /// **'{head} ••• {tail}'**
  String s3001_phoneMasked(String head, String tail);

  /// S30 (#223) S30.01 row when the phone is not verified.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xác minh số điện thoại'**
  String get s3001_phoneUnverified;

  /// S30 (#223) S30.01 business row.
  ///
  /// In vi, this message translates to:
  /// **'Bán vé có thu phí: cần xác minh doanh nghiệp'**
  String get s3001_businessNote;

  /// S30 (#223) S30.01 business row second line (mock).
  ///
  /// In vi, this message translates to:
  /// **'Mã số thuế, tài khoản nhận tiền đứng tên doanh nghiệp · làm sau cũng được'**
  String get s3001_businessSub;

  /// S30 (#223) S30.01 primary.
  ///
  /// In vi, this message translates to:
  /// **'Gửi yêu cầu'**
  String get s3001_submit;

  /// S30 (#223) S30.01 primary without a verified phone (→ S21.01).
  ///
  /// In vi, this message translates to:
  /// **'Xác minh số điện thoại'**
  String get s3001_verifyPhone;

  /// S30 (#223) S30.01 band for a suspended organizer.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản tổ chức đang bị tạm khoá · Liên hệ hỗ trợ'**
  String get s3001_suspended;

  /// S30 (#223) S30.01 name error.
  ///
  /// In vi, this message translates to:
  /// **'Tên 3–60 ký tự'**
  String get s3001_nameLength;

  /// S30 (#223) S30.01 bio error.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 300 ký tự'**
  String get s3001_bioLength;

  /// S30 (#223) S30.02 title.
  ///
  /// In vi, this message translates to:
  /// **'Nhận quản lý điểm'**
  String get s3002_title;

  /// S30 (#223) S30.02 search field.
  ///
  /// In vi, this message translates to:
  /// **'Tìm điểm chụp'**
  String get s3002_search;

  /// S30 (#223) S30.02 dimmed spot row.
  ///
  /// In vi, this message translates to:
  /// **'đã có chủ quản lý'**
  String get s3002_managed;

  /// S30 (#223) S30.02 spot row that can be claimed (mock).
  ///
  /// In vi, this message translates to:
  /// **'chưa có chủ quản lý'**
  String get s3002_unmanaged;

  /// S30 (#223) S30.02 spot row second line.
  ///
  /// In vi, this message translates to:
  /// **'{city} · {state}'**
  String s3002_spotMeta(String city, String state);

  /// S30 (#223) S30.02 proofs section.
  ///
  /// In vi, this message translates to:
  /// **'Minh chứng là ban quản lý'**
  String get s3002_proof;

  /// S30 (#223) S30.02 add a proof.
  ///
  /// In vi, this message translates to:
  /// **'+ Thêm tệp (hợp đồng thuê, quyết định giao quản lý)'**
  String get s3002_addFile;

  /// S30 (#223) S30.02 proof row second line.
  ///
  /// In vi, this message translates to:
  /// **'chỉ bạn và staff xem'**
  String get s3002_filePrivate;

  /// S30 (#223) S30.02 proof row second line with its size.
  ///
  /// In vi, this message translates to:
  /// **'{size} · chỉ bạn và staff xem'**
  String s3002_fileMeta(String size);

  /// S30 (#223) S30.02 remove a proof (tooltip).
  ///
  /// In vi, this message translates to:
  /// **'Bỏ tệp'**
  String get s3002_removeFile;

  /// S30 (#223) S30.02 review note (mock text; the spec abbreviates it).
  ///
  /// In vi, this message translates to:
  /// **'Staff duyệt trong 2 ngày làm việc. Được duyệt, bạn sửa được giá vé, giờ mở cửa, thợ tại điểm và đồng ý cho sự kiện của người khác ở đây.'**
  String get s3002_review;

  /// S30 (#223) S30.02 proposal link.
  ///
  /// In vi, this message translates to:
  /// **'Không thấy địa điểm của bạn? Gửi đề xuất điểm mới'**
  String get s3002_propose;

  /// S30 (#223) S30.02 proposal sheet title.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất điểm mới'**
  String get s3002_proposeTitle;

  /// S30 (#223) S30.02 proposal name.
  ///
  /// In vi, this message translates to:
  /// **'Tên địa điểm'**
  String get s3002_proposeName;

  /// S30 (#223) S30.02 proposal address.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ'**
  String get s3002_proposeAddress;

  /// S30 (#223) S30.02 proposal sheet button.
  ///
  /// In vi, this message translates to:
  /// **'Dùng đề xuất này'**
  String get s3002_proposeSend;

  /// S30 (#223) S30.02 the chosen proposal.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất: {name}'**
  String s3002_proposal(String name);

  /// S30 (#223) S30.02 proposal fields empty.
  ///
  /// In vi, this message translates to:
  /// **'Nhập tên và địa chỉ'**
  String get s3002_proposeRequired;

  /// S30 (#223) S30.02 nothing chosen yet.
  ///
  /// In vi, this message translates to:
  /// **'Chọn điểm bạn quản lý'**
  String get s3002_pickSpot;

  /// S30 (#223) S30.02 pending band.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ staff duyệt'**
  String get s3002_pending;

  /// S30 (#223) S30.02 rejected band.
  ///
  /// In vi, this message translates to:
  /// **'Bị từ chối: {reason}'**
  String s3002_rejected(String reason);

  /// S30 (#223) S30.02 rejected band without a reason.
  ///
  /// In vi, this message translates to:
  /// **'Bị từ chối'**
  String get s3002_rejectedPlain;

  /// S30 (#223) S30.02 resend after a rejection.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại'**
  String get s3002_resend;

  /// S30 (#223) S30.02 primary.
  ///
  /// In vi, this message translates to:
  /// **'Gửi yêu cầu'**
  String get s3002_submit;

  /// S30 (#223) S30.02 no proof.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ít nhất một tệp'**
  String get s3002_needFile;

  /// S30 (#223) S30.02 a fourth proof.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 3 tệp'**
  String get s3002_maxFiles;

  /// S30 (#223) S30.02 spot_managed.
  ///
  /// In vi, this message translates to:
  /// **'Điểm này đã có chủ quản lý. Liên hệ hỗ trợ nếu bạn là ban quản lý.'**
  String get s3002_managedError;

  /// S30 (#223) S30.02 limit_exceeded (one pending claim).
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã có một yêu cầu đang chờ duyệt cho điểm này.'**
  String get s3002_limit;

  /// S30 (#223) S30.02 sent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi yêu cầu'**
  String get s3002_sent;

  /// S30 (#223) S30.03 tab.
  ///
  /// In vi, this message translates to:
  /// **'Vào cửa'**
  String get s3003_tabEntry;

  /// S30 (#223) S30.03 tab.
  ///
  /// In vi, this message translates to:
  /// **'Thợ tại điểm · {n}'**
  String s3003_tabResidents(int n);

  /// S30 (#223) S30.03 tab.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin'**
  String get s3003_tabInfo;

  /// S30 (#223) S30.03 app bar action (→ S29.02).
  ///
  /// In vi, this message translates to:
  /// **'Xem trang điểm'**
  String get s3003_viewSpot;

  /// S30 (#223) S30.03 badge of the entry event on sale.
  ///
  /// In vi, this message translates to:
  /// **'Đang bán'**
  String get s3003_onSale;

  /// S30 (#223) S30.03 ticket card dates and hours.
  ///
  /// In vi, this message translates to:
  /// **'{from}–{to} · {open}–{close}'**
  String s3003_range(String from, String to, String open, String close);

  /// S30 (#223) S30.03 ticket card daily capacity.
  ///
  /// In vi, this message translates to:
  /// **'{n} khách/ngày'**
  String s3003_capacity(int n);

  /// S30 (#223) S30.03 ticket type line.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {price}'**
  String s3003_typeLine(String name, String price);

  /// S30 (#223) S30.03 more ticket types.
  ///
  /// In vi, this message translates to:
  /// **'+{n} loại'**
  String s3003_moreTypes(int n);

  /// S30 (#223) S30.03 empty ticket card.
  ///
  /// In vi, this message translates to:
  /// **'Chưa bán vé qua app · Khách đang thấy giá tham khảo'**
  String get s3003_noTickets;

  /// S30 (#223) S30.03 KPI line (spec {in} is {entered}: `in` is a Dart keyword).
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay: bán {sold} · vào {entered} · giữ {held}'**
  String s3003_kpiToday(int sold, int entered, int held);

  /// S30 (#223) S30.03 outline button (→ S30.06).
  ///
  /// In vi, this message translates to:
  /// **'Nhân viên soát vé'**
  String get s3003_gateStaff;

  /// S30 (#223) S30.03 outline button (→ S30.07).
  ///
  /// In vi, this message translates to:
  /// **'Quét mã'**
  String get s3003_scan;

  /// S30 (#223) S30.03 section.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện ở đây chờ bạn đồng ý'**
  String get s3003_pendingEvents;

  /// S30 (#223) S30.03 payout account row and primary (→ S06.06, Task 1b).
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản nhận tiền'**
  String get s3003_payout;

  /// S30 (#223) S30.03 payout account row second line.
  ///
  /// In vi, this message translates to:
  /// **'Đứng tên doanh nghiệp đã xác minh'**
  String get s3003_payoutBody;

  /// S30 (#223) S30.03 residents first row.
  ///
  /// In vi, this message translates to:
  /// **'Thêm thợ'**
  String get s3003_addResident;

  /// S30 (#223) S30.03 residents empty.
  ///
  /// In vi, this message translates to:
  /// **'Thêm thợ chụp thường xuyên ở đây để khách biết họ được miễn vé'**
  String get s3003_residentsEmpty;

  /// S30 (#223) S30.03 resident row.
  ///
  /// In vi, this message translates to:
  /// **'Miễn vé thợ và khách'**
  String get s3003_residentBoth;

  /// S30 (#223) S30.03 resident row.
  ///
  /// In vi, this message translates to:
  /// **'Miễn vé thợ'**
  String get s3003_residentProviderOnly;

  /// S30 (#223) S30.03 resident row.
  ///
  /// In vi, this message translates to:
  /// **'Miễn vé khách của thợ'**
  String get s3003_residentGuestsOnly;

  /// S30 (#223) S30.03 resident row without waivers.
  ///
  /// In vi, this message translates to:
  /// **'Không miễn vé'**
  String get s3003_residentNone;

  /// S30 (#223) S30.03 resident row guests cap.
  ///
  /// In vi, this message translates to:
  /// **'tối đa {n} khách'**
  String s3003_residentMax(int n);

  /// S30 (#223) S30.03 resident row end day.
  ///
  /// In vi, this message translates to:
  /// **'tới {date}'**
  String s3003_residentUntil(String date);

  /// S30 (#223) S30.03 resident row without an end.
  ///
  /// In vi, this message translates to:
  /// **'không hết hạn'**
  String get s3003_residentNoEnd;

  /// S30 (#223) S30.03 resident row after its end day.
  ///
  /// In vi, this message translates to:
  /// **'đã hết hạn'**
  String get s3003_residentExpired;

  /// S30 (#223) S30.03-residents sheet title.
  ///
  /// In vi, this message translates to:
  /// **'Thêm thợ tại điểm'**
  String get s3003_residentAddTitle;

  /// S30 (#223) S30.03-residents sheet title when editing.
  ///
  /// In vi, this message translates to:
  /// **'Sửa thợ tại điểm'**
  String get s3003_residentEditTitle;

  /// S30 (#223) S30.03-residents search.
  ///
  /// In vi, this message translates to:
  /// **'Tên, @username hoặc link hồ sơ'**
  String get s3003_residentSearch;

  /// S30 (#223) S30.03-residents candidate line.
  ///
  /// In vi, this message translates to:
  /// **'đang nhận đơn'**
  String get s3003_residentAccepting;

  /// S30 (#223) S30.03-residents no candidate.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy thợ đang nhận đơn'**
  String get s3003_residentNoMatch;

  /// S30 (#223) S30.03-residents switch.
  ///
  /// In vi, this message translates to:
  /// **'Miễn vé cho thợ'**
  String get s3003_waiveProvider;

  /// S30 (#223) S30.03-residents switch line.
  ///
  /// In vi, this message translates to:
  /// **'Thợ vào không cần vé'**
  String get s3003_waiveProviderSub;

  /// S30 (#223) S30.03-residents switch.
  ///
  /// In vi, this message translates to:
  /// **'Miễn vé cho khách của thợ'**
  String get s3003_waiveGuests;

  /// S30 (#223) S30.03-residents guests switch line.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa {n} khách mỗi buổi'**
  String s3003_maxGuests(int n);

  /// S30 (#223) S30.03-residents guests cap field.
  ///
  /// In vi, this message translates to:
  /// **'Số khách tối đa mỗi buổi'**
  String get s3003_maxGuestsField;

  /// S30 (#223) S30.03-residents guests cap hint.
  ///
  /// In vi, this message translates to:
  /// **'Để trống = không giới hạn'**
  String get s3003_maxGuestsHint;

  /// S30 (#223) S30.03-residents guests cap error.
  ///
  /// In vi, this message translates to:
  /// **'Số nguyên lớn hơn 0'**
  String get s3003_maxGuestsInvalid;

  /// S30 (#223) S30.03-residents end day.
  ///
  /// In vi, this message translates to:
  /// **'Hiệu lực tới'**
  String get s3003_validUntil;

  /// S30 (#223) S30.03-residents no end day.
  ///
  /// In vi, this message translates to:
  /// **'Không hết hạn'**
  String get s3003_noEnd;

  /// S30 (#223) S30.03-residents note (mock text).
  ///
  /// In vi, this message translates to:
  /// **'Thoả thuận giữa bạn và thợ (phí, hợp đồng) nằm ngoài app. Khách thấy nhãn \"Thợ tại điểm · miễn vé\".'**
  String get s3003_offApp;

  /// S30 (#223) S30.03-residents add button.
  ///
  /// In vi, this message translates to:
  /// **'Thêm'**
  String get s3003_addConfirm;

  /// S30 (#223) S30.03-residents save button when editing.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get s3003_saveResident;

  /// S30 (#223) S30.03-residents red text when editing.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ khỏi danh sách'**
  String get s3003_removeResidentLink;

  /// S30 (#223) S30.03 remove confirm button.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ thợ'**
  String get s3003_removeResident;

  /// S30 (#223) S30.03 remove confirm title.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ {name} khỏi thợ tại điểm?'**
  String s3003_removeResidentTitle(String name);

  /// S30 (#223) S30.03 limit_exceeded.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 50 thợ tại điểm'**
  String get s3003_residentLimit;

  /// S30 (#223) S30.03 not_accepting_orders.
  ///
  /// In vi, this message translates to:
  /// **'Thợ này đang không nhận đơn'**
  String get s3003_notAccepting;

  /// S30 (#223) S30.03 info field.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả'**
  String get s3003_description;

  /// S30 (#223) S30.03 info field.
  ///
  /// In vi, this message translates to:
  /// **'Mẹo chụp (mỗi dòng một mẹo)'**
  String get s3003_tips;

  /// S30 (#223) S30.03 info cover.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh bìa'**
  String get s3003_cover;

  /// S30 (#223) S30.03 info cover button.
  ///
  /// In vi, this message translates to:
  /// **'Đổi ảnh bìa'**
  String get s3003_changeCover;

  /// S30 (#223) S30.03 info cover picked, not saved yet.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh mới: {name}'**
  String s3003_coverPicked(String name);

  /// S30 (#223) S30.03 info section.
  ///
  /// In vi, this message translates to:
  /// **'Giờ mở cửa'**
  String get s3003_openHours;

  /// S30 (#223) S30.03 info section (spots.access).
  ///
  /// In vi, this message translates to:
  /// **'Giá tham khảo'**
  String get s3003_refPrices;

  /// S30 (#223) S30.03 info switch (access type ticket).
  ///
  /// In vi, this message translates to:
  /// **'Thu phí vào cửa'**
  String get s3003_ticketed;

  /// S30 (#223) S30.03 info fee label.
  ///
  /// In vi, this message translates to:
  /// **'Nhãn'**
  String get s3003_feeLabel;

  /// S30 (#223) S30.03 info fee amount.
  ///
  /// In vi, this message translates to:
  /// **'Giá (₫)'**
  String get s3003_feeAmount;

  /// S30 (#223) S30.03 info add fee line.
  ///
  /// In vi, this message translates to:
  /// **'+ Thêm giá'**
  String get s3003_addFee;

  /// S30 (#223) S30.03 info remove fee (tooltip).
  ///
  /// In vi, this message translates to:
  /// **'Bỏ dòng giá'**
  String get s3003_removeFee;

  /// S30 (#223) S30.03 info fee lines cap.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 6 dòng giá'**
  String get s3003_feesMax;

  /// S30 (#223) S30.03 info fee line error.
  ///
  /// In vi, this message translates to:
  /// **'Nhập nhãn và giá lớn hơn 0'**
  String get s3003_feeInvalid;

  /// S30 (#223) S30.03 info note (≤ 120).
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú'**
  String get s3003_feeNote;

  /// S30 (#223) S30.03 info note error.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 120 ký tự'**
  String get s3003_noteLength;

  /// S30 (#223) S30.03 info footnote (mock caption).
  ///
  /// In vi, this message translates to:
  /// **'Tên, toạ độ, bán kính và mùa chỉ staff sửa.'**
  String get s3003_staffOnly;

  /// S30 (#223) S30.03 primary.
  ///
  /// In vi, this message translates to:
  /// **'Tạo vé vào cửa'**
  String get s3003_create;

  /// S30 (#223) S30.03 primary with an entry event on sale.
  ///
  /// In vi, this message translates to:
  /// **'Sửa vé vào cửa'**
  String get s3003_edit;

  /// S30 (#223) S30.03 primary without a verified business (→ S21.04).
  ///
  /// In vi, this message translates to:
  /// **'Xác minh doanh nghiệp để bán vé'**
  String get s3003_verifyBusiness;

  /// S30 (#223) S30.03 info tab primary.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get s3003_save;

  /// S30 (#223) S30.03 saved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu'**
  String get s3003_saved;

  /// S30 (#223) S30.04 title.
  ///
  /// In vi, this message translates to:
  /// **'Vé vào cửa'**
  String get s3004_title;

  /// S30 (#223) S30.04 name.
  ///
  /// In vi, this message translates to:
  /// **'Tên'**
  String get s3004_name;

  /// S30 (#223) S30.04 first day.
  ///
  /// In vi, this message translates to:
  /// **'Từ ngày'**
  String get s3004_from;

  /// S30 (#223) S30.04 last day.
  ///
  /// In vi, this message translates to:
  /// **'Tới ngày'**
  String get s3004_to;

  /// S30 (#223) S30.04 opening time.
  ///
  /// In vi, this message translates to:
  /// **'Mở'**
  String get s3004_open;

  /// S30 (#223) S30.04 closing time.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get s3004_close;

  /// S30 (#223) S30.04 daily capacity (empty = no cap).
  ///
  /// In vi, this message translates to:
  /// **'Tối đa/ngày'**
  String get s3004_capacity;

  /// S30 (#223) S30.04 daily capacity hint.
  ///
  /// In vi, this message translates to:
  /// **'Để trống = không giới hạn'**
  String get s3004_capacityHint;

  /// S30 (#223) S30.04 daily capacity error.
  ///
  /// In vi, this message translates to:
  /// **'Số nguyên lớn hơn 0'**
  String get s3004_capacityInvalid;

  /// S30 (#223) S30.04 closed weekdays.
  ///
  /// In vi, this message translates to:
  /// **'Nghỉ trong tuần'**
  String get s3004_closedWeekdays;

  /// S30 (#223) S30.04 closed days.
  ///
  /// In vi, this message translates to:
  /// **'Ngày nghỉ lẻ'**
  String get s3004_closedDays;

  /// S30 (#223) S30.04 add a closed day.
  ///
  /// In vi, this message translates to:
  /// **'+ Thêm ngày nghỉ'**
  String get s3004_addClosedDay;

  /// S30 (#223) S30.04 closed days cap.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 30 ngày nghỉ lẻ'**
  String get s3004_closedDaysMax;

  /// S30 (#223) S30.04 ticket types header.
  ///
  /// In vi, this message translates to:
  /// **'Loại vé · {n} / 6'**
  String s3004_types(int n);

  /// S30 (#223) S30.04 add a ticket type.
  ///
  /// In vi, this message translates to:
  /// **'+ Thêm loại'**
  String get s3004_addType;

  /// S30 (#223) S30.04 a seventh type.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 6 loại vé'**
  String get s3004_typesMax;

  /// S30 (#223) S30.04 no ticket type.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ít nhất một loại vé'**
  String get s3004_typesEmpty;

  /// S30 (#223) S30.04 type sheet title.
  ///
  /// In vi, this message translates to:
  /// **'Thêm loại vé'**
  String get s3004_typeSheetAdd;

  /// S30 (#223) S30.04 type sheet title when editing.
  ///
  /// In vi, this message translates to:
  /// **'Sửa loại vé'**
  String get s3004_typeSheetEdit;

  /// S30 (#223) S30.04 type name.
  ///
  /// In vi, this message translates to:
  /// **'Tên loại vé'**
  String get s3004_typeName;

  /// S30 (#223) S30.04 type price.
  ///
  /// In vi, this message translates to:
  /// **'Giá (₫)'**
  String get s3004_typePrice;

  /// S30 (#223) S30.04 type sheet button.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get s3004_typeSave;

  /// S30 (#223) S30.04 a sold type can only be hidden.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn loại vé'**
  String get s3004_hideType;

  /// S30 (#223) S30.04 show a hidden type again.
  ///
  /// In vi, this message translates to:
  /// **'Hiện lại loại vé'**
  String get s3004_showType;

  /// S30 (#223) S30.04 hidden type row.
  ///
  /// In vi, this message translates to:
  /// **'đang ẩn'**
  String get s3004_hidden;

  /// S30 (#223) S30.04 delete an unsold type.
  ///
  /// In vi, this message translates to:
  /// **'Xoá loại vé'**
  String get s3004_deleteType;

  /// S30 (#223) S30.04 note (mock text; the spec abbreviates it).
  ///
  /// In vi, this message translates to:
  /// **'Khung giờ chỉ là tên loại vé, app không kiểm giờ vào.'**
  String get s3004_note;

  /// S30 (#223) S30.04 refund and payout note.
  ///
  /// In vi, this message translates to:
  /// **'Khách huỷ trước 48 giờ hoàn 100%. Tiền vé chuyển cho bạn sau ngày tham quan 1 ngày + 48 giờ.'**
  String get s3004_refundNote;

  /// S30 (#223) S30.04 primary when creating.
  ///
  /// In vi, this message translates to:
  /// **'Mở bán'**
  String get s3004_submit;

  /// S30 (#223) S30.04 primary when editing.
  ///
  /// In vi, this message translates to:
  /// **'Lưu thay đổi'**
  String get s3004_saveChanges;

  /// S30 (#223) S30.04 created.
  ///
  /// In vi, this message translates to:
  /// **'Đã mở bán'**
  String get s3004_published;

  /// S30 (#223) S30.04 edited.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu thay đổi'**
  String get s3004_saved;

  /// S30 (#223) S30.04 range error.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 180 ngày'**
  String get s3004_rangeTooLong;

  /// S30 (#223) S30.04 start error.
  ///
  /// In vi, this message translates to:
  /// **'Ngày bắt đầu không ở quá khứ'**
  String get s3004_startPast;

  /// S30 (#223) S30.04 end error.
  ///
  /// In vi, this message translates to:
  /// **'Ngày kết thúc không trước ngày bắt đầu'**
  String get s3004_endBeforeStart;

  /// S30 (#223) S30.04 time field error.
  ///
  /// In vi, this message translates to:
  /// **'Giờ dạng 06:00'**
  String get s3004_timeFormat;

  /// S30 (#223) S30.04 hours error.
  ///
  /// In vi, this message translates to:
  /// **'Giờ đóng cửa phải sau giờ mở cửa'**
  String get s3004_hoursInvalid;

  /// S30 (#223) S30.04 type name error.
  ///
  /// In vi, this message translates to:
  /// **'Tên 3–40 ký tự'**
  String get s3004_typeNameLength;

  /// S30 (#223) S30.04 type price error.
  ///
  /// In vi, this message translates to:
  /// **'Giá là số nguyên lớn hơn 0'**
  String get s3004_typePriceInvalid;

  /// S30 (#223) S30.04 capacity under a day's sold tickets.
  ///
  /// In vi, this message translates to:
  /// **'Ngày {day} đã bán {n} vé, không giảm dưới số đó'**
  String s3004_capacityBelowSold(String day, int n);

  /// S30 (#223) S30.04 business_required.
  ///
  /// In vi, this message translates to:
  /// **'Cần xác minh doanh nghiệp và tài khoản nhận tiền để bán vé'**
  String get s3004_businessRequired;

  /// S30 (#223) S30.04 not_spot_manager.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không còn quản lý điểm này'**
  String get s3004_notManager;

  /// S30 (#223) S30.06 title.
  ///
  /// In vi, this message translates to:
  /// **'Nhân viên soát vé'**
  String get s3006_title;

  /// S30 (#223) S30.06 app bar count.
  ///
  /// In vi, this message translates to:
  /// **'{n} / 10'**
  String s3006_count(int n);

  /// S30 (#223) S30.06 primary.
  ///
  /// In vi, this message translates to:
  /// **'Mời nhân viên'**
  String get s3006_invite;

  /// S30 (#223) S30.06 invite field (an @username answers not_found until usernames exist).
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại hoặc @username'**
  String get s3006_target;

  /// S30 (#223) S30.06 invite field empty.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số điện thoại'**
  String get s3006_targetRequired;

  /// S30 (#223) S30.06 invite sheet button.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lời mời'**
  String get s3006_inviteSend;

  /// S30 (#223) S30.06 invite sent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi lời mời'**
  String get s3006_inviteSent;

  /// S30 (#223) S30.06 scope note (mock text; the spec abbreviates it).
  ///
  /// In vi, this message translates to:
  /// **'Nhân viên chỉ mở được màn quét mã và số người đã vào hôm nay. Không thấy doanh thu, số điện thoại khách, không sửa được gì.'**
  String get s3006_scope;

  /// S30 (#223) S30.06 empty list.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có nhân viên soát vé'**
  String get s3006_empty;

  /// S30 (#223) S30.06 badge.
  ///
  /// In vi, this message translates to:
  /// **'Đang làm'**
  String get s3006_active;

  /// S30 (#223) S30.06 badge.
  ///
  /// In vi, this message translates to:
  /// **'Đã mời'**
  String get s3006_invited;

  /// S30 (#223) S30.06 active row line.
  ///
  /// In vi, this message translates to:
  /// **'{n} mã hôm nay'**
  String s3006_scansToday(int n);

  /// S30 (#223) S30.06 invited row line.
  ///
  /// In vi, this message translates to:
  /// **'mời {n} giờ trước'**
  String s3006_invitedAgo(int n);

  /// S30 (#223) S30.06 red text and confirm button.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ'**
  String get s3006_remove;

  /// S30 (#223) S30.06 remove confirm title.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ {name} khỏi nhân viên soát vé?'**
  String s3006_removeTitle(String name);

  /// S30 (#223) S30.06 removed.
  ///
  /// In vi, this message translates to:
  /// **'Đã gỡ nhân viên'**
  String get s3006_removed;

  /// S30 (#223) S30.06 limit.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 10 nhân viên'**
  String get s3006_limit;

  /// S30 (#223) S30.06 not_found.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy tài khoản'**
  String get s3006_notFound;

  /// S30 (#223) S30.06 invitee sheet title.
  ///
  /// In vi, this message translates to:
  /// **'{org} mời bạn soát vé'**
  String s3006_inviteTitle(String org);

  /// S30 (#223) S30.06 invitee accept.
  ///
  /// In vi, this message translates to:
  /// **'Nhận'**
  String get s3006_accept;

  /// S30 (#223) S30.06 invitee decline.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get s3006_decline;

  /// S30 (#223) S30.06 invitee accepted.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã nhận soát vé'**
  String get s3006_accepted;

  /// S30 (#223) S30.06 invitee declined.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối lời mời'**
  String get s3006_declined;

  /// S30 (#223) S30.06 invitee sheet after 72 h.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời đã hết hạn'**
  String get s3006_expired;

  /// S30 (#223) S12.03-entry summary line.
  ///
  /// In vi, this message translates to:
  /// **'{from}–{to} · {n} loại vé'**
  String s1203_range(String from, String to, int n);

  /// S30 (#223) S12.03-entry day chip.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay'**
  String get s1203_today;

  /// S30 (#223) S12.03-entry calendar chip.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày'**
  String get s1203_pickDay;

  /// S30 (#223) S12.03-entry KPI line (spec {in} is {entered}).
  ///
  /// In vi, this message translates to:
  /// **'Đã bán {sold}/{cap} · đã vào {entered} · doanh thu {amount}'**
  String s1203_dayKpi(int sold, int cap, int entered, String amount);

  /// S30 (#223) S12.03-entry KPI line without a daily cap.
  ///
  /// In vi, this message translates to:
  /// **'Đã bán {sold} · đã vào {entered} · doanh thu {amount}'**
  String s1203_dayKpiNoCap(int sold, int entered, String amount);

  /// S30 (#223) S12.03-entry per-type table.
  ///
  /// In vi, this message translates to:
  /// **'Theo loại vé'**
  String get s1203_byType;

  /// S30 (#223) S12.03-entry per-type row.
  ///
  /// In vi, this message translates to:
  /// **'{n} · {amount}'**
  String s1203_typeRow(int n, String amount);

  /// S30 (#223) S12.03-entry empty table.
  ///
  /// In vi, this message translates to:
  /// **'Chưa bán vé nào ngày này'**
  String get s1203_noSales;

  /// S30 (#223) S12.03-entry red text.
  ///
  /// In vi, this message translates to:
  /// **'Đóng ngày này'**
  String get s1203_closeDay;

  /// S30 (#223) S12.03-entry confirm title.
  ///
  /// In vi, this message translates to:
  /// **'Đóng ngày {day}?'**
  String s1203_closeDayTitle(String day);

  /// S30 (#223) S12.03-entry confirm body.
  ///
  /// In vi, this message translates to:
  /// **'{n} vé · hoàn {amount} cho khách. Khách nhận thông báo ngay.'**
  String s1203_closeDayBody(int n, String amount);

  /// S30 (#223) S12.03-entry confirm button (red).
  ///
  /// In vi, this message translates to:
  /// **'Đóng ngày'**
  String get s1203_closeDayConfirm;

  /// S30 (#223) S12.03-entry closed.
  ///
  /// In vi, this message translates to:
  /// **'Đã đóng ngày {day}'**
  String s1203_closeDone(String day);

  /// S30 (#223) S12.03-entry a closed day.
  ///
  /// In vi, this message translates to:
  /// **'Ngày này đã đóng · vé đã bán được hoàn 100%'**
  String get s1203_closed;

  /// S30 (#223) S12.03-entry secondary (→ S30.04).
  ///
  /// In vi, this message translates to:
  /// **'Sửa'**
  String get s1203_edit;

  /// S30 (#223) S12.03-entry primary (→ S30.07).
  ///
  /// In vi, this message translates to:
  /// **'Quét mã'**
  String get s1203_scan;

  /// S30 (#223) S09.02 row (→ S30.01).
  ///
  /// In vi, this message translates to:
  /// **'Tổ chức sự kiện / quản lý địa điểm'**
  String get s0902_organizer;

  /// S30 (#223) S09.02 row for an organizer (→ S30.03, or S30.02 without a spot).
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm của tôi'**
  String get s0902_mySpots;

  /// S30 (#223) S09.02 row for active gate staff (→ S30.07).
  ///
  /// In vi, this message translates to:
  /// **'Soát vé · {spot}'**
  String s0902_gate(String spot);

  /// S30 (#223) Keep button of the S30 confirm sheets.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get s30_keep;

  /// S30 (#223) An S30 call failed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được, thử lại.'**
  String get s30_error;

  /// S30 (#223) An S30 call failed offline.
  ///
  /// In vi, this message translates to:
  /// **'Chưa kết nối được, thử lại.'**
  String get s30_network;

  /// S30 (#223) S30 sheet close (tooltip).
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get s30_close;

  /// S30 (#223) S21.04 intro for an organizer (Task 1b); the studio intro speaks of the Studio seal.
  ///
  /// In vi, this message translates to:
  /// **'Cần để bán vé có thu phí và nhận tiền vé vào tài khoản đứng tên doanh nghiệp.'**
  String get s2104_organizerIntro;

  /// S30 (#223) S30.05 title.
  ///
  /// In vi, this message translates to:
  /// **'Vé vào cửa'**
  String get s3005_title;

  /// S30 (#223) S30.05 calendar chip.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày'**
  String get s3005_pickDay;

  /// S30 (#223) S30.05 sold-out day.
  ///
  /// In vi, this message translates to:
  /// **'Hết vé'**
  String get s3005_soldOut;

  /// S30 (#223) S30.05 a sold-out day chip.
  ///
  /// In vi, this message translates to:
  /// **'{day} · Hết vé'**
  String s3005_dayChipSoldOut(String day);

  /// S30 (#223) S30.05 total line.
  ///
  /// In vi, this message translates to:
  /// **'{n} vé · {day}'**
  String s3005_total(int n, String day);

  /// S30 (#223) S30.05 note.
  ///
  /// In vi, this message translates to:
  /// **'Một mã QR cho cả nhóm, đưa ở cổng.'**
  String get s3005_oneQr;

  /// S30 (#223) S30.05 refund note.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ trước 48 giờ (trước {cutoff}) hoàn 100%, sau đó không hoàn.'**
  String s3005_refund(String cutoff);

  /// S30 (#223) S30.05 primary.
  ///
  /// In vi, this message translates to:
  /// **'Thanh toán {amount}'**
  String s3005_pay(String amount);

  /// S30 (#223) S30.05 sold_out_day.
  ///
  /// In vi, this message translates to:
  /// **'Ngày này vừa hết vé. Chọn ngày khác.'**
  String get s3005_soldOutError;

  /// S30 (#223) S30.05 day_closed.
  ///
  /// In vi, this message translates to:
  /// **'Ngày này đóng cửa.'**
  String get s3005_dayClosed;

  /// S30 (#223) S30.05 limit.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 10 vé mỗi đơn'**
  String get s3005_limit;

  /// S30 (#223) S30.05 toast after payment.
  ///
  /// In vi, this message translates to:
  /// **'Đã mua {n} vé'**
  String s3005_bought(int n);

  /// S30 (#223) S30.05 spot card meta.
  ///
  /// In vi, this message translates to:
  /// **'Mở cửa {hours} · {org}'**
  String s3005_spotMeta(String hours, String org);

  /// S30 (#223) S30.05 no entry event on sale.
  ///
  /// In vi, this message translates to:
  /// **'Điểm này chưa bán vé qua app'**
  String get s3005_noSale;

  /// S30 (#223) S30.05 no open day.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ngày mở bán trong 14 ngày tới'**
  String get s3005_noDays;

  /// S30 (#223) S30.05 conflict.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã có vé chờ thanh toán ngày này'**
  String get s3005_conflict;

  /// S30 (#223) S30.05 stepper minus.
  ///
  /// In vi, this message translates to:
  /// **'Bớt một vé {type}'**
  String s3005_less(String type);

  /// S30 (#223) S30.05 stepper plus.
  ///
  /// In vi, this message translates to:
  /// **'Thêm một vé {type}'**
  String s3005_more(String type);

  /// S30 (#223) S30.07 hint.
  ///
  /// In vi, this message translates to:
  /// **'Đưa mã QR vào khung'**
  String get s3007_hint;

  /// S30 (#223) S30.07 manual entry.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã 8 ký tự'**
  String get s3007_manual;

  /// S30 (#223) S30.07 today count (contract {in} renamed).
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay: {entered} / {sold} khách đã vào'**
  String s3007_today(int entered, int sold);

  /// S30 (#223) S30.07 success.
  ///
  /// In vi, this message translates to:
  /// **'Đã vào · {n} người'**
  String s3007_entered(int n);

  /// S30 (#223) S30.07 shooter success.
  ///
  /// In vi, this message translates to:
  /// **'Đang chụp · {name}'**
  String s3007_shooting(String name);

  /// S30 (#223) S30.07 venue gate success.
  ///
  /// In vi, this message translates to:
  /// **'Vào cổng · {n} người'**
  String s3007_gate(int n);

  /// S30 (#223) S30.07 wrong_day.
  ///
  /// In vi, this message translates to:
  /// **'Vé ngày {day}'**
  String s3007_wrongDay(String day);

  /// S30 (#223) S30.07 wrong_day note.
  ///
  /// In vi, this message translates to:
  /// **'Khách đổi ngày bằng cách huỷ vé (trước 48 giờ) và mua lại. Không cho vào bằng vé này hôm nay.'**
  String get s3007_wrongDayNote;

  /// S30 (#223) S30.07 already_checked_in.
  ///
  /// In vi, this message translates to:
  /// **'Đã vào lúc {time}'**
  String s3007_already(String time);

  /// S30 (#223) S30.07 too_early.
  ///
  /// In vi, this message translates to:
  /// **'Mở quét từ {time}'**
  String s3007_tooEarly(String time);

  /// S30 (#223) S30.07 refunded.
  ///
  /// In vi, this message translates to:
  /// **'Vé đã hoàn'**
  String get s3007_refunded;

  /// S30 (#223) S30.07 not_your_pass.
  ///
  /// In vi, this message translates to:
  /// **'Mã này không thuộc sự kiện hoặc buổi chụp của bạn'**
  String get s3007_notYours;

  /// S30 (#223) S30.07 not_found.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy mã'**
  String get s3007_notFound;

  /// S30 (#223) S30.07 secondary.
  ///
  /// In vi, this message translates to:
  /// **'Quét tiếp'**
  String get s3007_next;

  /// S30 (#223) S30.07 shooter secondary.
  ///
  /// In vi, this message translates to:
  /// **'Về buổi chụp'**
  String get s3007_backToShoot;

  /// S30 (#223) S30.07 limit_exceeded: the scanner's 20 refused scans of the hour are spent (final fix D-I3).
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã quét sai quá nhiều lần. Thử lại sau ít phút.'**
  String get s3007_limitExceeded;

  /// S30 (#223) S30.07 offline.
  ///
  /// In vi, this message translates to:
  /// **'Chưa quét được, kiểm tra kết nối'**
  String get s3007_offline;

  /// S30 (#223) S30.07 other failure.
  ///
  /// In vi, this message translates to:
  /// **'Chưa quét được, thử lại'**
  String get s3007_failed;

  /// S30 (#223) S30.07 offline retry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get s3007_retry;

  /// S30 (#223) S30.07 torch.
  ///
  /// In vi, this message translates to:
  /// **'Đèn pin'**
  String get s3007_torch;

  /// S30 (#223) S30.07 primer.
  ///
  /// In vi, this message translates to:
  /// **'Mở cài đặt'**
  String get s3007_openSettings;

  /// S30 (#223) S30.07 title (event check-in or no gate).
  ///
  /// In vi, this message translates to:
  /// **'Quét mã'**
  String get s3007_title;

  /// S30 (#223) S30.07 title for the gate.
  ///
  /// In vi, this message translates to:
  /// **'Soát vé · {spot}'**
  String s3007_gateTitle(String spot);

  /// S30 (#223) S30.07 camera primer.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép dùng camera để quét mã'**
  String get s3007_cameraTitle;

  /// S30 (#223) S30.07 camera primer benefit.
  ///
  /// In vi, this message translates to:
  /// **'Mã được đọc ngay trên máy, không lưu ảnh.'**
  String get s3007_cameraBody;

  /// S30 (#223) S30.07 camera unavailable.
  ///
  /// In vi, this message translates to:
  /// **'Camera không dùng được. Nhập mã 8 ký tự.'**
  String get s3007_cameraOff;

  /// S30 (#223) S30.07 manual field hint.
  ///
  /// In vi, this message translates to:
  /// **'VE-XXXX-XXXX'**
  String get s3007_manualHint;

  /// S30 (#223) S30.07 manual submit.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra'**
  String get s3007_manualSubmit;

  /// S30 (#223) S30.07 manual invalid.
  ///
  /// In vi, this message translates to:
  /// **'Mã gồm 8 ký tự chữ và số'**
  String get s3007_manualInvalid;

  /// S30 (#223) S30.07-booking ticket line.
  ///
  /// In vi, this message translates to:
  /// **'Khách đã mua vé vào cửa cho bạn qua app. Nhân viên cổng quét cùng mã này.'**
  String get s3007_ticketBought;

  /// S30 (#223) S30.07-booking ticket line.
  ///
  /// In vi, this message translates to:
  /// **'Bạn được miễn vé (thợ tại điểm).'**
  String get s3007_ticketWaived;

  /// S30 (#223) S30.07-booking ticket line.
  ///
  /// In vi, this message translates to:
  /// **'Khách tự mua vé tại cổng.'**
  String get s3007_ticketOnSite;

  /// S30 (#223) S29.02-entry block title.
  ///
  /// In vi, this message translates to:
  /// **'Vào cửa'**
  String get s2902_entry;

  /// S30 (#223) S29.02-entry button.
  ///
  /// In vi, this message translates to:
  /// **'Mua vé'**
  String get s2902_buy;

  /// S30 (#223) S29.02-entry seller.
  ///
  /// In vi, this message translates to:
  /// **'Bán bởi {org}'**
  String s2902_soldBy(String org);

  /// S30 (#223) S29.02-entry reference.
  ///
  /// In vi, this message translates to:
  /// **'Giá tham khảo · cập nhật {date}'**
  String s2902_refPrice(String date);

  /// S30 (#223) S29.02-entry tag.
  ///
  /// In vi, this message translates to:
  /// **'Thợ tại điểm · miễn vé'**
  String get s2902_resident;

  /// S30 (#223) S29.02-entry tag (provider only).
  ///
  /// In vi, this message translates to:
  /// **'Thợ tại điểm · miễn vé thợ'**
  String get s2902_residentProvider;

  /// S30 (#223) S29.02-entry line.
  ///
  /// In vi, this message translates to:
  /// **'Cần vé cho bạn và thợ ≈ {amount}'**
  String s2902_needTickets(String amount);

  /// S30 (#223) S29.02-entry price row.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {price}'**
  String s2902_typePrice(String name, String price);

  /// S30 (#223) S29.04 note at a ticketed spot.
  ///
  /// In vi, this message translates to:
  /// **'Điểm này thu vé ≈ {amount}/người. Bạn chưa thuộc thợ tại điểm, khách sẽ mua vé cho bạn.'**
  String s2904_entryNote(String amount);

  /// S30 (#223) S04.03-entry card.
  ///
  /// In vi, this message translates to:
  /// **'Vé vào cửa · {day}'**
  String s0403_entryCard(String day);

  /// S30 (#223) S04.03-entry switch label.
  ///
  /// In vi, this message translates to:
  /// **'Mua vé vào cửa cùng booking'**
  String get s0403_entrySwitch;

  /// S30 (#223) S04.03-entry customer row.
  ///
  /// In vi, this message translates to:
  /// **'{type} · bạn'**
  String s0403_entryCustomer(String type);

  /// S30 (#223) S04.03-entry provider row.
  ///
  /// In vi, this message translates to:
  /// **'Vé cho thợ'**
  String get s0403_entryProvider;

  /// S30 (#223) S04.03-entry provider row with name.
  ///
  /// In vi, this message translates to:
  /// **'Vé cho thợ ({name})'**
  String s0403_entryProviderName(String name);

  /// S30 (#223) S04.03-entry waived provider.
  ///
  /// In vi, this message translates to:
  /// **'Thợ tại điểm · miễn vé'**
  String get s0403_entryWaivedProvider;

  /// S30 (#223) S04.03-entry all waived.
  ///
  /// In vi, this message translates to:
  /// **'Bạn và thợ được miễn vé'**
  String get s0403_entryWaivedAll;

  /// S30 (#223) S04.03-entry switched off.
  ///
  /// In vi, this message translates to:
  /// **'Tự mua vé tại cổng ≈ {amount}'**
  String s0403_entryOff(String amount);

  /// S30 (#223) S04.03-entry money line.
  ///
  /// In vi, this message translates to:
  /// **'Vé vào cửa × {n}'**
  String s0403_entryLine(int n);

  /// S30 (#223) S04.03-entry note.
  ///
  /// In vi, this message translates to:
  /// **'Tiền buổi chụp chuyển cho thợ, tiền vé chuyển cho địa điểm.'**
  String get s0403_twoPayees;

  /// S30 (#223) S04.03-entry reference-only section.
  ///
  /// In vi, this message translates to:
  /// **'Chi phí tại chỗ (không qua app)'**
  String get s0403_onSite;

  /// S30 (#223) S04.03-entry reference-only line.
  ///
  /// In vi, this message translates to:
  /// **'Vé vào cửa ≈ {amount} × 2 (bạn và thợ)'**
  String s0403_onSiteTickets(String amount);

  /// S30 (#223) S04.03-entry sold_out_day.
  ///
  /// In vi, this message translates to:
  /// **'Ngày này vừa hết vé vào cửa. Tắt vé hoặc chọn ngày khác.'**
  String get s0403_soldOutDay;

  /// S30 (#223) S04.03-entry day_closed.
  ///
  /// In vi, this message translates to:
  /// **'Điểm đóng cửa ngày này. Chọn ngày khác.'**
  String get s0403_dayClosed;

  /// S30 (#223) S05.02-pass title.
  ///
  /// In vi, this message translates to:
  /// **'Mã gặp thợ'**
  String get s0502_passTitle;

  /// S30 (#223) S05.02-pass hint.
  ///
  /// In vi, this message translates to:
  /// **'Thợ quét mã này khi gặp bạn'**
  String get s0502_passHint;

  /// S30 (#223) S05.02-pass without tickets.
  ///
  /// In vi, this message translates to:
  /// **'Đưa mã cho {name} khi gặp'**
  String s0502_passShow(String name);

  /// S30 (#223) S05.02-pass with tickets.
  ///
  /// In vi, this message translates to:
  /// **'Đưa mã cho {name} khi gặp, và cho nhân viên ở cổng.'**
  String s0502_passShowGate(String name);

  /// S30 (#223) S05.02-pass tickets.
  ///
  /// In vi, this message translates to:
  /// **'Kèm {n} vé vào cửa'**
  String s0502_passTickets(int n);

  /// S30 (#223) S05.02-pass meta.
  ///
  /// In vi, this message translates to:
  /// **'{day} · {time} · {place}'**
  String s0502_passWhen(String day, String time, String place);

  /// S30 (#223) S05.02-pass semantics.
  ///
  /// In vi, this message translates to:
  /// **'Mở mã toàn màn hình'**
  String get s0502_passOpen;

  /// S30 (#223) S05.02 entry line.
  ///
  /// In vi, this message translates to:
  /// **'Đã gồm vé vào cửa cho bạn và thợ'**
  String get s0502_entryIncluded;

  /// S30 (#223) S05.02 entry line.
  ///
  /// In vi, this message translates to:
  /// **'Tự mua tại cổng ≈ {amount}'**
  String s0502_entryOnSite(String amount);

  /// S30 (#223) S05.02-askshot title.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp có diễn ra không?'**
  String get s0502_askTitle;

  /// S30 (#223) S05.02-askshot body.
  ///
  /// In vi, this message translates to:
  /// **'{name} chưa quét mã của bạn hôm {day}. Cho chúng tôi biết để giữ đúng tiền của bạn.'**
  String s0502_askBody(String name, String day);

  /// S30 (#223) S05.02-askshot option.
  ///
  /// In vi, this message translates to:
  /// **'Có, đã chụp'**
  String get s0502_askYes;

  /// S30 (#223) S05.02-askshot option.
  ///
  /// In vi, this message translates to:
  /// **'Thợ quên quét mã'**
  String get s0502_askYesSub;

  /// S30 (#223) S05.02-askshot option.
  ///
  /// In vi, this message translates to:
  /// **'Không diễn ra'**
  String get s0502_askNo;

  /// S30 (#223) S05.02-askshot option.
  ///
  /// In vi, this message translates to:
  /// **'Mở khiếu nại, tiền vẫn được giữ'**
  String get s0502_askNoSub;

  /// S30 (#223) S05.02-askshot note.
  ///
  /// In vi, this message translates to:
  /// **'Không trả lời trong 48 giờ thì coi như đã chụp.'**
  String get s0502_askTimeout;

  /// S30 (#223) S05.02-askshot primary.
  ///
  /// In vi, this message translates to:
  /// **'Gửi'**
  String get s0502_askSend;

  /// S30 (#223) S05.02 notice reopening the question.
  ///
  /// In vi, this message translates to:
  /// **'Trả lời: buổi chụp có diễn ra không?'**
  String get s0502_askOpen;

  /// S30 (#223) S05.02-askshot after yes.
  ///
  /// In vi, this message translates to:
  /// **'Đã ghi nhận, cảm ơn bạn'**
  String get s0502_askThanks;

  /// S30 (#223) S05.02 timeline step.
  ///
  /// In vi, this message translates to:
  /// **'Đang chụp'**
  String get timelineShooting;

  /// S30 (#223) S05.03 switch.
  ///
  /// In vi, this message translates to:
  /// **'Giữ vé vào cửa'**
  String get s0503_keepTickets;

  /// S30 (#223) S05.03 switch subtitle.
  ///
  /// In vi, this message translates to:
  /// **'Vé vẫn dùng được ngày {day}'**
  String s0503_keepTicketsSub(String day);

  /// S30 (#223) S06.01-scan button / S30.07 title.
  ///
  /// In vi, this message translates to:
  /// **'Quét mã khách'**
  String get s0601_scan;

  /// S30 (#223) S06.01-scan before start − 2 h.
  ///
  /// In vi, this message translates to:
  /// **'Mở lúc {time}'**
  String s0601_scanOpensAt(String time);

  /// S30 (#223) S06.01-scan ticket line.
  ///
  /// In vi, this message translates to:
  /// **'khách đã mua vé cho bạn'**
  String get s0601_ticketBought;

  /// S30 (#223) S06.01-scan ticket line.
  ///
  /// In vi, this message translates to:
  /// **'bạn được miễn vé'**
  String get s0601_ticketWaived;

  /// S30 (#223) S06.01-scan ticket line.
  ///
  /// In vi, this message translates to:
  /// **'khách tự mua vé tại cổng ≈ {amount}'**
  String s0601_ticketOnSite(String amount);

  /// S30 (#223) S06.01-scan badge.
  ///
  /// In vi, this message translates to:
  /// **'Đang chụp'**
  String get s0601_shooting;

  /// S30 (#223) S06.01-scan button.
  ///
  /// In vi, this message translates to:
  /// **'Đã chụp xong'**
  String get s0601_markShot;

  /// S30 (#223) S11.04-entry tag.
  ///
  /// In vi, this message translates to:
  /// **'Vé vào cửa'**
  String get s1104_entry;

  /// S30 (#223) S11.04-entry day.
  ///
  /// In vi, this message translates to:
  /// **'Ngày tham quan {day} · {hours}'**
  String s1104_entryDay(String day, String hours);

  /// S30 (#223) S11.04-entry checked in.
  ///
  /// In vi, this message translates to:
  /// **'Đã vào {time}'**
  String s1104_checkedIn(String time);

  /// S30 (#223) S11.04-entry day closed.
  ///
  /// In vi, this message translates to:
  /// **'Ngày đóng cửa · đang hoàn 100%'**
  String get s1104_dayClosed;

  /// S30 (#223) S11.04-entry past the cutoff.
  ///
  /// In vi, this message translates to:
  /// **'Đã qua mốc huỷ'**
  String get s1104_pastCutoff;

  /// S30 (#223) S11.04-entry hint.
  ///
  /// In vi, this message translates to:
  /// **'Đưa mã cho nhân viên ở cổng. Dùng được cả nhóm, một lần.'**
  String get s1104_gateHint;

  /// S30 (#223) S11.04-entry cancel label.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ vé · hoàn 100% (tới {cutoff})'**
  String s1104_cancelUntil(String cutoff);

  /// S30 (#223) S11.04-entry: a refund due for another reason than a closed day (event cancelled, organizer suspended). Copy not in organizer.md (controller ruling, Task 9 fix round 1).
  ///
  /// In vi, this message translates to:
  /// **'Đang hoàn 100%'**
  String get s1104_refunding;

  /// S30 (#223) Task 10. S12.01-venue section title.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm · bắt buộc'**
  String get s1201_venue;

  /// S30 (#223) Task 10. S12.01-venue option.
  ///
  /// In vi, this message translates to:
  /// **'Điểm có chủ quản lý'**
  String get s1201_venueManaged;

  /// S30 (#223) Task 10. S12.01-venue option hint (mock #S12.01-venue; not in organizer.md).
  ///
  /// In vi, this message translates to:
  /// **'Cần chủ điểm đồng ý'**
  String get s1201_venueManagedHint;

  /// S30 (#223) Task 10. S12.01-venue option.
  ///
  /// In vi, this message translates to:
  /// **'Nơi có thu phí vào cửa'**
  String get s1201_venuePaid;

  /// S30 (#223) Task 10. S12.01-venue option hint (mock; not in organizer.md).
  ///
  /// In vi, this message translates to:
  /// **'Khu du lịch, công viên'**
  String get s1201_venuePaidHint;

  /// S30 (#223) Task 10. S12.01-venue option.
  ///
  /// In vi, this message translates to:
  /// **'Nơi công cộng'**
  String get s1201_venuePublic;

  /// S30 (#223) Task 10. S12.01-venue option hint (mock; not in organizer.md).
  ///
  /// In vi, this message translates to:
  /// **'Không thu phí'**
  String get s1201_venuePublicHint;

  /// S30 (#223) Task 10. S12.01-venue paid place name (the event's place name).
  ///
  /// In vi, this message translates to:
  /// **'Tên nơi tổ chức'**
  String get s1201_placeName;

  /// S30 (#223) Task 10. S12.01-venue paid place segment.
  ///
  /// In vi, this message translates to:
  /// **'Đã gồm phí vào cửa'**
  String get s1201_feeIncluded;

  /// S30 (#223) Task 10. S12.01-venue paid place segment.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gồm'**
  String get s1201_feeNotIncluded;

  /// S30 (#223) Task 10. S12.01-venue reference entry fee per guest (mock label 'Phí vào cửa tham khảo / người'; organizer.md key wins).
  ///
  /// In vi, this message translates to:
  /// **'Giá tham khảo (₫)'**
  String get s1201_feeAmount;

  /// S30 (#223) Task 10. S12.01-venue public-place commitment tick.
  ///
  /// In vi, this message translates to:
  /// **'Tôi tự chịu trách nhiệm xin phép theo quy định địa phương'**
  String get s1201_commitment;

  /// S30 (#223) Task 10. S12.01-venue terms tick (every host).
  ///
  /// In vi, this message translates to:
  /// **'Tôi đồng ý điều khoản tổ chức sự kiện.'**
  String get s1201_terms;

  /// S30 (#223) Task 10. S12.01-venue error.
  ///
  /// In vi, this message translates to:
  /// **'Chọn loại địa điểm'**
  String get s1201_venueRequired;

  /// S30 (#223) Task 10. S12.01-venue error.
  ///
  /// In vi, this message translates to:
  /// **'Chọn đã gồm hay chưa gồm phí vào cửa'**
  String get s1201_feeRequired;

  /// S30 (#223) Task 10. S12.01-venue error: not included without an amount (domain entryFee; not in organizer.md).
  ///
  /// In vi, this message translates to:
  /// **'Nhập giá vé vào cửa tham khảo'**
  String get s1201_amountRequired;

  /// S30 (#223) Task 10. S12.01-venue error.
  ///
  /// In vi, this message translates to:
  /// **'Tick cam kết để đăng ở nơi công cộng'**
  String get s1201_commitmentRequired;

  /// S30 (#223) Task 10. S12.01-venue error.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý điều khoản để đăng'**
  String get s1201_termsRequired;

  /// S30 (#223) Task 10. S12.01-venue error: a managed spot without a spot (not in organizer.md).
  ///
  /// In vi, this message translates to:
  /// **'Chọn một điểm có chủ quản lý'**
  String get s1201_managedSpotRequired;

  /// S30 (#223) Task 10. S12.01-venue error: the domain venueSpot refuses a managed_spot venue at a spot without a manager (not in organizer.md).
  ///
  /// In vi, this message translates to:
  /// **'Điểm này chưa có chủ quản lý. Chọn loại địa điểm khác.'**
  String get s1201_spotNotManaged;

  /// S30 (#223) Task 10. S12.01-venue error: the domain refuses a paid/public venue at a managed spot (invalid_argument kind; not in organizer.md).
  ///
  /// In vi, this message translates to:
  /// **'Điểm này có chủ quản lý: chọn “Điểm có chủ quản lý”.'**
  String get s1201_spotManaged;

  /// S30 (#223) Task 10. S12.01-venue note for a managed spot of someone else.
  ///
  /// In vi, this message translates to:
  /// **'Chủ điểm cần đồng ý trong 72 giờ. Sự kiện ở trạng thái nháp tới lúc đó.'**
  String get s1201_consentNote;

  /// S30 (#223) Task 10. S11.02/S11.03 entry-fee line (no S11.02-fee frame: organizer.md copy).
  ///
  /// In vi, this message translates to:
  /// **'Đã gồm vé vào cửa'**
  String get s1102_feeIncluded;

  /// S30 (#223) Task 10. S11.02/S11.03 entry-fee line.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gồm vé vào cửa ≈ {amount} · trả tại cổng'**
  String s1102_feeNotIncluded(String amount);

  /// S30 (#223) Task 10. S11.02/S11.03: the venue fee inside the price (Decision 16).
  ///
  /// In vi, this message translates to:
  /// **'gồm phí quản lý địa điểm {amount}'**
  String s1102_venueFee(String amount);

  /// S30 (#223) Task 10. S11.02 price line: '{price} · gồm phí quản lý địa điểm {y}' (mock caption).
  ///
  /// In vi, this message translates to:
  /// **'{price} · {fee}'**
  String s1102_priceWithVenueFee(String price, String fee);

  /// S30 (#223) Task 10. S11.02-venue-consent title. Mock #S11.02-venue-consent wins over organizer.md 'Sự kiện xin tổ chức tại {spot}' (Decision 20, ledgered).
  ///
  /// In vi, this message translates to:
  /// **'Tổ chức tại {spot}?'**
  String s1102_consentTitle(String spot);

  /// S30 (#223) Task 10. S11.02-venue-consent event line (mock).
  ///
  /// In vi, this message translates to:
  /// **'{host} · {when} · tối đa {n} khách · {price}'**
  String s1102_consentMeta(String host, String when, int n, String price);

  /// S30 (#223) Task 10. S11.02-venue-consent price per ticket (mock).
  ///
  /// In vi, this message translates to:
  /// **'{price}/vé'**
  String s1102_pricePerTicket(String price);

  /// S30 (#223) Task 10. S11.02-venue-consent fee field.
  ///
  /// In vi, this message translates to:
  /// **'Phí quản lý mỗi khách'**
  String get s1102_consentFee;

  /// S30 (#223) Task 10. S11.02-venue-consent note. The mock says the fee is added to the price; Decision 16 (fee inside the price) wins (ledgered).
  ///
  /// In vi, this message translates to:
  /// **'Phí nằm trong giá vé của khách và gồm cả vào cổng: nhân viên của bạn quét vé sự kiện ở cổng. Tiền chuyển cho bạn sau khi sự kiện kết thúc.'**
  String get s1102_consentBody;

  /// S30 (#223) Task 10. S11.02-venue-consent deadline (mock).
  ///
  /// In vi, this message translates to:
  /// **'Còn {left} để trả lời.'**
  String s1102_consentLeft(String left);

  /// S30 (#223) Task 10. S11.02-venue-consent hint: fee locked at 0 without a business (mock caption; business_required).
  ///
  /// In vi, this message translates to:
  /// **'Xác minh doanh nghiệp để thu phí quản lý'**
  String get s1102_consentFeeLocked;

  /// S30 (#223) Task 10. S11.02-venue-consent hint: a free event is accepted with fee 0 only (Decision 16).
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện miễn phí: không thu phí quản lý'**
  String get s1102_consentFeeFree;

  /// S30 (#223) Task 10. S11.02-venue-consent error: fee must be below the price (invalid_argument venueFeePerGuest).
  ///
  /// In vi, this message translates to:
  /// **'Phí phải thấp hơn giá vé {price}'**
  String s1102_consentFeeTooHigh(String price);

  /// S30 (#223) Task 10. S11.02-venue-consent error: deadline_passed.
  ///
  /// In vi, this message translates to:
  /// **'Đã quá hạn trả lời. Sự kiện đã bị huỷ.'**
  String get s1102_consentExpired;

  /// S30 (#223) Task 10. S11.02-venue-consent primary.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý'**
  String get s1102_consentAccept;

  /// S30 (#223) Task 10. S11.02-venue-consent red text and the red confirm.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get s1102_consentDecline;

  /// S30 (#223) Task 10. S11.02-venue-consent confirm title.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối sự kiện này?'**
  String get s1102_consentDeclineTitle;

  /// S30 (#223) Task 10. S11.02-venue-consent confirm body (mock caption).
  ///
  /// In vi, this message translates to:
  /// **'Chủ sự kiện nhận thông báo và sự kiện nháp bị huỷ.'**
  String get s1102_consentDeclineBody;

  /// S30 (#223) Task 10. S11.02-venue-consent toast.
  ///
  /// In vi, this message translates to:
  /// **'Đã đồng ý'**
  String get s1102_consentAccepted;

  /// S30 (#223) Task 10. S11.02-venue-consent toast.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối'**
  String get s1102_consentDeclinedDone;

  /// S30 (#223) Task 10. S11.02 bar for the spot manager of a pending-venue draft: reopens the consent sheet.
  ///
  /// In vi, this message translates to:
  /// **'Trả lời yêu cầu'**
  String get s1102_consentRespond;

  /// S30 (#223) Task 10. S12.01 publish toast when only the consent request was sent.
  ///
  /// In vi, this message translates to:
  /// **'Chờ địa điểm đồng ý'**
  String get s1102_consentPending;

  /// S30 (#223) Task 10. S12.03 venue line of an event at a managed spot.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm: {status} · phí quản lý {amount}'**
  String s1203_venueStatus(String status, String amount);

  /// S30 (#223) Task 10. S12.03 venue line without a fee (never '0₫').
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm: {status}'**
  String s1203_venueStatusNoFee(String status);

  /// S30 (#223) Task 10. S12.03 venue consent state words.
  ///
  /// In vi, this message translates to:
  /// **'{state, select, pending{chờ đồng ý} accepted{đã đồng ý} declined{đã từ chối} expired{hết hạn trả lời} other{chưa hỏi}}'**
  String s1203_venueConsent(String state);

  /// S30 (#223) Task 10. S30.03 pending venue request line (mock).
  ///
  /// In vi, this message translates to:
  /// **'{host} · {n} khách · hết hạn sau {left}'**
  String s3003_pendingMeta(String host, int n, String left);

  /// No description provided for @detailDeliveryDue.
  ///
  /// In vi, this message translates to:
  /// **'Hạn bàn giao {date}'**
  String detailDeliveryDue(String date);

  /// No description provided for @detailDeliveryOverdue.
  ///
  /// In vi, this message translates to:
  /// **'Hạn bàn giao {date} · đã quá {n} ngày'**
  String detailDeliveryOverdue(String date, int n);

  /// No description provided for @lateDeliverySection.
  ///
  /// In vi, this message translates to:
  /// **'Bàn giao ảnh'**
  String get lateDeliverySection;

  /// No description provided for @lateDeliveryOverdueLabel.
  ///
  /// In vi, this message translates to:
  /// **'Quá hạn'**
  String get lateDeliveryOverdueLabel;

  /// No description provided for @lateDeliveryTitle.
  ///
  /// In vi, this message translates to:
  /// **'{name} chưa bàn giao đúng hạn (trước {date})'**
  String lateDeliveryTitle(String name, String date);

  /// No description provided for @lateDeliveryBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có thể chờ thêm hoặc huỷ phần bàn giao và nhận lại mốc 2.'**
  String get lateDeliveryBody;

  /// No description provided for @lateDeliveryCancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ phần bàn giao'**
  String get lateDeliveryCancel;

  /// No description provided for @lateCancelTitle.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ phần bàn giao?'**
  String get lateCancelTitle;

  /// No description provided for @lateCancelRefundRow.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn mốc 2 cho bạn'**
  String get lateCancelRefundRow;

  /// No description provided for @lateCancelKeepRow.
  ///
  /// In vi, this message translates to:
  /// **'{name} giữ mốc 1 (buổi chụp)'**
  String lateCancelKeepRow(String name);

  /// No description provided for @lateCancelNote.
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp được tính là hoàn thành, bạn sẽ không nhận ảnh. Nếu {name} bàn giao sau khi huỷ thì không còn qua app.'**
  String lateCancelNote(String name);

  /// No description provided for @lateCancelWait.
  ///
  /// In vi, this message translates to:
  /// **'Chờ thêm'**
  String get lateCancelWait;

  /// No description provided for @lateCancelConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ phần bàn giao'**
  String get lateCancelConfirm;

  /// No description provided for @lateCancelDoneToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ phần bàn giao · hoàn {amount}'**
  String lateCancelDoneToast(String amount);

  /// No description provided for @lateCancelNotLate.
  ///
  /// In vi, this message translates to:
  /// **'Chưa quá hạn bàn giao.'**
  String get lateCancelNotLate;

  /// No description provided for @lateCancelDisputed.
  ///
  /// In vi, this message translates to:
  /// **'Booking đang khiếu nại, không huỷ được.'**
  String get lateCancelDisputed;

  /// No description provided for @lateCancelAlreadyDelivered.
  ///
  /// In vi, this message translates to:
  /// **'{name} vừa nộp bàn giao. Xem bàn giao trước khi quyết định.'**
  String lateCancelAlreadyDelivered(String name);

  /// No description provided for @detailLateCancelledProvider.
  ///
  /// In vi, this message translates to:
  /// **'Khách đã huỷ phần bàn giao vì quá hạn (hạn {date}). Bạn giữ mốc 1, mốc 2 đã hoàn cho khách.'**
  String detailLateCancelledProvider(String date);

  /// No description provided for @timelineLateCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ phần bàn giao · hoàn {amount}'**
  String timelineLateCancelled(String amount);

  /// No description provided for @earningsMilestoneRefundedSuffix.
  ///
  /// In vi, this message translates to:
  /// **' · mốc {n} đã hoàn cho khách'**
  String earningsMilestoneRefundedSuffix(int n);

  /// No description provided for @s0808_title.
  ///
  /// In vi, this message translates to:
  /// **'Gói dịch vụ'**
  String get s0808_title;

  /// No description provided for @s0808_add.
  ///
  /// In vi, this message translates to:
  /// **'Thêm gói'**
  String get s0808_add;

  /// No description provided for @s0808_empty.
  ///
  /// In vi, this message translates to:
  /// **'Thêm gói đầu tiên để khách đặt được bạn'**
  String get s0808_empty;

  /// No description provided for @s0808_lastOff.
  ///
  /// In vi, this message translates to:
  /// **'Khách sẽ không đặt được bạn cho tới khi bật lại một gói'**
  String get s0808_lastOff;

  /// No description provided for @s0808_lastOffTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tắt gói cuối cùng?'**
  String get s0808_lastOffTitle;

  /// No description provided for @s0808_lastOffConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Tắt gói'**
  String get s0808_lastOffConfirm;

  /// No description provided for @s0808_lastOffKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ bật'**
  String get s0808_lastOffKeep;

  /// No description provided for @s0808_toggle.
  ///
  /// In vi, this message translates to:
  /// **'Bật gói {name}'**
  String s0808_toggle(String name);

  /// No description provided for @s0808_loadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được gói dịch vụ'**
  String get s0808_loadError;

  /// No description provided for @s0808_saveFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu được, thử lại nhé'**
  String get s0808_saveFailed;

  /// No description provided for @s0808_workRow.
  ///
  /// In vi, this message translates to:
  /// **'Gói và bảng giá'**
  String get s0808_workRow;

  /// No description provided for @s0808_addonsLink.
  ///
  /// In vi, this message translates to:
  /// **'Gói dịch vụ'**
  String get s0808_addonsLink;

  /// No description provided for @s0808_sort.
  ///
  /// In vi, this message translates to:
  /// **'Sắp xếp'**
  String get s0808_sort;

  /// No description provided for @s0808_sortTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sắp xếp gói'**
  String get s0808_sortTitle;

  /// No description provided for @s0808_done.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get s0808_done;

  /// No description provided for @s0808_sortHint.
  ///
  /// In vi, this message translates to:
  /// **'Kéo, hoặc dùng nút Lên / Xuống. Thứ tự này hiện ở hồ sơ và khi khách chọn gói.'**
  String get s0808_sortHint;

  /// No description provided for @s0808_dragHandle.
  ///
  /// In vi, this message translates to:
  /// **'Kéo để sắp xếp'**
  String get s0808_dragHandle;

  /// No description provided for @s0808_moveUp.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển lên'**
  String get s0808_moveUp;

  /// No description provided for @s0808_moveDown.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển xuống'**
  String get s0808_moveDown;

  /// No description provided for @s0808_hiddenChip.
  ///
  /// In vi, this message translates to:
  /// **'Đang ẩn'**
  String get s0808_hiddenChip;

  /// No description provided for @s0808_photosEdited.
  ///
  /// In vi, this message translates to:
  /// **'{count} ảnh chỉnh'**
  String s0808_photosEdited(int count);

  /// No description provided for @s0808_dayPricing.
  ///
  /// In vi, this message translates to:
  /// **'Giá theo ngày'**
  String get s0808_dayPricing;

  /// No description provided for @s0808_dayPricingSummary.
  ///
  /// In vi, this message translates to:
  /// **'{names} · {n} chuỗi'**
  String s0808_dayPricingSummary(String names, int n);

  /// No description provided for @s0808_activeHint.
  ///
  /// In vi, this message translates to:
  /// **'{n} gói đang bật · giá dưới là giá ngày thường'**
  String s0808_activeHint(int n);

  /// No description provided for @s0808_ruleLine.
  ///
  /// In vi, this message translates to:
  /// **'{name} {price}'**
  String s0808_ruleLine(String name, String price);

  /// No description provided for @s0810_save.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get s0810_save;

  /// No description provided for @s0810_close.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get s0810_close;

  /// No description provided for @s0810_errorPast.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ chọn từ hôm nay trở đi'**
  String get s0810_errorPast;

  /// No description provided for @s0810_deleteBody.
  ///
  /// In vi, this message translates to:
  /// **'Booking đã đặt giữ giá cũ.'**
  String get s0810_deleteBody;

  /// No description provided for @s0810_deleteConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xoá'**
  String get s0810_deleteConfirm;

  /// No description provided for @s0810_deleteKeep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get s0810_deleteKeep;

  /// No description provided for @s0810_title.
  ///
  /// In vi, this message translates to:
  /// **'Giá theo ngày'**
  String get s0810_title;

  /// No description provided for @s0810_listTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chuỗi giá'**
  String get s0810_listTitle;

  /// No description provided for @s0810_listTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Danh sách chuỗi'**
  String get s0810_listTooltip;

  /// No description provided for @s0810_calendarTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Lịch'**
  String get s0810_calendarTooltip;

  /// No description provided for @s0810_packageChip.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {price}'**
  String s0810_packageChip(String name, String price);

  /// No description provided for @s0810_seriesCard.
  ///
  /// In vi, this message translates to:
  /// **'Chuỗi của gói'**
  String get s0810_seriesCard;

  /// No description provided for @s0810_legendRule.
  ///
  /// In vi, this message translates to:
  /// **'chuỗi'**
  String get s0810_legendRule;

  /// No description provided for @s0810_legendException.
  ///
  /// In vi, this message translates to:
  /// **'ngoại lệ'**
  String get s0810_legendException;

  /// No description provided for @s0810_legendBase.
  ///
  /// In vi, this message translates to:
  /// **'mờ = giá thường'**
  String get s0810_legendBase;

  /// No description provided for @s0810_add.
  ///
  /// In vi, this message translates to:
  /// **'Đặt giá'**
  String get s0810_add;

  /// No description provided for @s0810_sheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đặt giá'**
  String get s0810_sheetTitle;

  /// No description provided for @s0810_templates.
  ///
  /// In vi, this message translates to:
  /// **'Mẫu nhanh'**
  String get s0810_templates;

  /// No description provided for @s0810_priceFor.
  ///
  /// In vi, this message translates to:
  /// **'Giá · {name}'**
  String s0810_priceFor(String name);

  /// No description provided for @s0810_from.
  ///
  /// In vi, this message translates to:
  /// **'Từ'**
  String get s0810_from;

  /// No description provided for @s0810_to.
  ///
  /// In vi, this message translates to:
  /// **'Tới'**
  String get s0810_to;

  /// No description provided for @s0810_repeat.
  ///
  /// In vi, this message translates to:
  /// **'Lặp lại'**
  String get s0810_repeat;

  /// No description provided for @s0810_cycle.
  ///
  /// In vi, this message translates to:
  /// **'Chu kỳ'**
  String get s0810_cycle;

  /// No description provided for @s0810_weekly.
  ///
  /// In vi, this message translates to:
  /// **'Hằng tuần'**
  String get s0810_weekly;

  /// No description provided for @s0810_yearly.
  ///
  /// In vi, this message translates to:
  /// **'Hằng năm'**
  String get s0810_yearly;

  /// No description provided for @s0810_lunar.
  ///
  /// In vi, this message translates to:
  /// **'Theo âm lịch'**
  String get s0810_lunar;

  /// No description provided for @s0810_solarLine.
  ///
  /// In vi, this message translates to:
  /// **'{from} – {to} mỗi năm'**
  String s0810_solarLine(String from, String to);

  /// No description provided for @s0810_solarLineOne.
  ///
  /// In vi, this message translates to:
  /// **'{day} mỗi năm'**
  String s0810_solarLineOne(String day);

  /// No description provided for @s0810_lunarLine.
  ///
  /// In vi, this message translates to:
  /// **'{from} – {to} âm lịch mỗi năm · năm sau là {next}'**
  String s0810_lunarLine(String from, String to, String next);

  /// No description provided for @s0810_lunarLineOne.
  ///
  /// In vi, this message translates to:
  /// **'{day} âm lịch mỗi năm · năm sau là {next}'**
  String s0810_lunarLineOne(String day, String next);

  /// No description provided for @s0810_leapNote.
  ///
  /// In vi, this message translates to:
  /// **'Tháng {m} năm nay nhuận, chuỗi lặp theo tháng {m} chính'**
  String s0810_leapNote(String m);

  /// No description provided for @s0810_name.
  ///
  /// In vi, this message translates to:
  /// **'Tên (tuỳ chọn)'**
  String get s0810_name;

  /// No description provided for @s0810_applyTo.
  ///
  /// In vi, this message translates to:
  /// **'Áp cho'**
  String get s0810_applyTo;

  /// No description provided for @s0810_applyOne.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ gói {name}'**
  String s0810_applyOne(String name);

  /// No description provided for @s0810_applyAll.
  ///
  /// In vi, this message translates to:
  /// **'Mọi gói, cùng tỉ lệ'**
  String get s0810_applyAll;

  /// No description provided for @s0810_delete.
  ///
  /// In vi, this message translates to:
  /// **'Xoá chuỗi'**
  String get s0810_delete;

  /// No description provided for @s0810_deleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xoá chuỗi này?'**
  String get s0810_deleteTitle;

  /// No description provided for @s0810_dayTitle.
  ///
  /// In vi, this message translates to:
  /// **'{weekday} {day}/{month}'**
  String s0810_dayTitle(String weekday, String day, String month);

  /// No description provided for @s0810_dayPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá ngày này'**
  String get s0810_dayPrice;

  /// No description provided for @s0810_applyScope.
  ///
  /// In vi, this message translates to:
  /// **'Áp dụng cho'**
  String get s0810_applyScope;

  /// No description provided for @s0810_scopeDay.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ ngày này'**
  String get s0810_scopeDay;

  /// No description provided for @s0810_scopeFollowing.
  ///
  /// In vi, this message translates to:
  /// **'Ngày này và các ngày sau trong chuỗi'**
  String get s0810_scopeFollowing;

  /// No description provided for @s0810_scopeAll.
  ///
  /// In vi, this message translates to:
  /// **'Cả chuỗi {name}'**
  String s0810_scopeAll(String name);

  /// No description provided for @s0810_removeDay.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ngày này khỏi chuỗi'**
  String get s0810_removeDay;

  /// No description provided for @s0810_endFrom.
  ///
  /// In vi, this message translates to:
  /// **'Kết thúc chuỗi từ ngày này'**
  String get s0810_endFrom;

  /// No description provided for @s0810_overridden.
  ///
  /// In vi, this message translates to:
  /// **'{loser} {price} bị {winner} thay'**
  String s0810_overridden(String loser, String price, String winner);

  /// No description provided for @s0810_ruleWeekly.
  ///
  /// In vi, this message translates to:
  /// **'Hằng tuần · {days}'**
  String s0810_ruleWeekly(String days);

  /// No description provided for @s0810_ruleYearly.
  ///
  /// In vi, this message translates to:
  /// **'Hằng năm · {from} – {to}'**
  String s0810_ruleYearly(String from, String to);

  /// No description provided for @s0810_ruleYearlyDay.
  ///
  /// In vi, this message translates to:
  /// **'Hằng năm · {day}'**
  String s0810_ruleYearlyDay(String day);

  /// No description provided for @s0810_ruleYearlyLunar.
  ///
  /// In vi, this message translates to:
  /// **'Hằng năm · {from} – {to} (âm lịch)'**
  String s0810_ruleYearlyLunar(String from, String to);

  /// No description provided for @s0810_ruleYearlyLunarDay.
  ///
  /// In vi, this message translates to:
  /// **'Hằng năm · {day} (âm lịch)'**
  String s0810_ruleYearlyLunarDay(String day);

  /// No description provided for @s0810_ruleOnce.
  ///
  /// In vi, this message translates to:
  /// **'Một lần · {from} – {to}'**
  String s0810_ruleOnce(String from, String to);

  /// No description provided for @s0810_ruleOnceDay.
  ///
  /// In vi, this message translates to:
  /// **'Một lần · {day}'**
  String s0810_ruleOnceDay(String day);

  /// No description provided for @s0810_lunarMonthTwelve.
  ///
  /// In vi, this message translates to:
  /// **'{day} Chạp'**
  String s0810_lunarMonthTwelve(String day);

  /// No description provided for @s0810_lunarMonthOne.
  ///
  /// In vi, this message translates to:
  /// **'{day} Giêng'**
  String s0810_lunarMonthOne(String day);

  /// No description provided for @s0810_exceptions.
  ///
  /// In vi, this message translates to:
  /// **'{n} ngoại lệ'**
  String s0810_exceptions(int n);

  /// No description provided for @s0810_exceptionsDetail.
  ///
  /// In vi, this message translates to:
  /// **'{n} ngoại lệ ({detail})'**
  String s0810_exceptionsDetail(int n, String detail);

  /// No description provided for @s0810_exceptionPrice.
  ///
  /// In vi, this message translates to:
  /// **'{day}: {price}'**
  String s0810_exceptionPrice(String day, String price);

  /// No description provided for @s0810_exceptionSkip.
  ///
  /// In vi, this message translates to:
  /// **'{day}: bỏ'**
  String s0810_exceptionSkip(String day);

  /// No description provided for @s0810_nextOccurrence.
  ///
  /// In vi, this message translates to:
  /// **'lần tới {range}'**
  String s0810_nextOccurrence(String range);

  /// No description provided for @s0810_unnamed.
  ///
  /// In vi, this message translates to:
  /// **'Giá riêng'**
  String get s0810_unnamed;

  /// No description provided for @s0810_groupTitle.
  ///
  /// In vi, this message translates to:
  /// **'{name} · giá thường {price}'**
  String s0810_groupTitle(String name, String price);

  /// No description provided for @s0810_noRules.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có chuỗi · mọi ngày {price}'**
  String s0810_noRules(String price);

  /// No description provided for @s0810_noneSummary.
  ///
  /// In vi, this message translates to:
  /// **'Cuối tuần và ngày lễ lấy bằng giá thường'**
  String get s0810_noneSummary;

  /// No description provided for @s0810_noPackages.
  ///
  /// In vi, this message translates to:
  /// **'Thêm gói trước ở Gói dịch vụ'**
  String get s0810_noPackages;

  /// No description provided for @s0810_noPackagesAction.
  ///
  /// In vi, this message translates to:
  /// **'Thêm gói'**
  String get s0810_noPackagesAction;

  /// No description provided for @s0810_errorPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá phải lớn hơn 0'**
  String get s0810_errorPrice;

  /// No description provided for @s0810_errorPriceHigh.
  ///
  /// In vi, this message translates to:
  /// **'Giá tối đa 1.000.000.000₫'**
  String get s0810_errorPriceHigh;

  /// No description provided for @s0810_errorTooLong.
  ///
  /// In vi, this message translates to:
  /// **'Khoảng tối đa 92 ngày'**
  String get s0810_errorTooLong;

  /// No description provided for @s0810_errorTooFar.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ chọn trong 2 năm tới'**
  String get s0810_errorTooFar;

  /// No description provided for @s0810_errorWeekdays.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ít nhất một thứ'**
  String get s0810_errorWeekdays;

  /// No description provided for @s0810_errorLimit.
  ///
  /// In vi, this message translates to:
  /// **'Gói này đã có 30 chuỗi'**
  String get s0810_errorLimit;

  /// No description provided for @s0810_errorExceptionLimit.
  ///
  /// In vi, this message translates to:
  /// **'Chuỗi này đã có 50 ngoại lệ'**
  String get s0810_errorExceptionLimit;

  /// No description provided for @s0810_errorLeapDay.
  ///
  /// In vi, this message translates to:
  /// **'Ngày 29/2 không lặp hằng năm được'**
  String get s0810_errorLeapDay;

  /// No description provided for @s0810_saved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu giá'**
  String get s0810_saved;

  /// No description provided for @s0810_deleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã xoá chuỗi'**
  String get s0810_deleted;

  /// No description provided for @s0810_loadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được giá theo ngày'**
  String get s0810_loadError;

  /// No description provided for @s0810_clearException.
  ///
  /// In vi, this message translates to:
  /// **'Về giá chuỗi'**
  String get s0810_clearException;

  /// No description provided for @s0810_clearExceptionOf.
  ///
  /// In vi, this message translates to:
  /// **'Về giá chuỗi {name}'**
  String s0810_clearExceptionOf(String name);

  /// No description provided for @s0810_exceptionSpoken.
  ///
  /// In vi, this message translates to:
  /// **'ngoại lệ'**
  String get s0810_exceptionSpoken;

  /// No description provided for @s0810_dayRemoved.
  ///
  /// In vi, this message translates to:
  /// **'Đã bỏ ngày khỏi chuỗi'**
  String get s0810_dayRemoved;

  /// No description provided for @s0810_seriesEnded.
  ///
  /// In vi, this message translates to:
  /// **'Đã kết thúc chuỗi'**
  String get s0810_seriesEnded;

  /// No description provided for @s0810_errorNameContact.
  ///
  /// In vi, this message translates to:
  /// **'Tên không được chứa số điện thoại hay đường link'**
  String get s0810_errorNameContact;

  /// No description provided for @s0810_removeDayTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ngày này khỏi chuỗi?'**
  String get s0810_removeDayTitle;

  /// No description provided for @s0810_removeDayConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ngày'**
  String get s0810_removeDayConfirm;

  /// No description provided for @s0810_endFromTitle.
  ///
  /// In vi, this message translates to:
  /// **'Kết thúc chuỗi từ ngày này?'**
  String get s0810_endFromTitle;

  /// No description provided for @s0810_endFromConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Kết thúc'**
  String get s0810_endFromConfirm;

  /// No description provided for @s0810_endedCount.
  ///
  /// In vi, this message translates to:
  /// **'Đã kết thúc · {n}'**
  String s0810_endedCount(int n);

  /// No description provided for @s0809_titleNew.
  ///
  /// In vi, this message translates to:
  /// **'Thêm gói'**
  String get s0809_titleNew;

  /// No description provided for @s0809_titleEdit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa gói'**
  String get s0809_titleEdit;

  /// No description provided for @s0809_edited.
  ///
  /// In vi, this message translates to:
  /// **'Số ảnh chỉnh'**
  String get s0809_edited;

  /// No description provided for @s0809_save.
  ///
  /// In vi, this message translates to:
  /// **'Lưu gói'**
  String get s0809_save;

  /// No description provided for @s0809_hide.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn gói'**
  String get s0809_hide;

  /// No description provided for @s0809_price.
  ///
  /// In vi, this message translates to:
  /// **'Giá ngày thường'**
  String get s0809_price;

  /// No description provided for @s0809_rulesLink.
  ///
  /// In vi, this message translates to:
  /// **'Giá theo ngày'**
  String get s0809_rulesLink;

  /// No description provided for @s0809_noRules.
  ///
  /// In vi, this message translates to:
  /// **'Cuối tuần, ngày lễ: đặt ở Giá theo ngày sau khi lưu'**
  String get s0809_noRules;

  /// No description provided for @s0809_keepsOld.
  ///
  /// In vi, this message translates to:
  /// **'Booking đã đặt giữ giá cũ.'**
  String get s0809_keepsOld;

  /// No description provided for @s0809_discardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thay đổi?'**
  String get s0809_discardTitle;

  /// No description provided for @s0809_discardBody.
  ///
  /// In vi, this message translates to:
  /// **'Những gì bạn vừa nhập sẽ mất.'**
  String get s0809_discardBody;

  /// No description provided for @s0809_discardConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ'**
  String get s0809_discardConfirm;

  /// No description provided for @s0809_discardKeep.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục sửa'**
  String get s0809_discardKeep;

  /// No description provided for @setupPriceNote.
  ///
  /// In vi, this message translates to:
  /// **'Cuối tuần, ngày lễ: đặt ở Giá theo ngày sau khi xong hồ sơ.'**
  String get setupPriceNote;

  /// No description provided for @s0809_nameLength.
  ///
  /// In vi, this message translates to:
  /// **'Tên 2–60 ký tự'**
  String get s0809_nameLength;

  /// No description provided for @s0809_priceRequired.
  ///
  /// In vi, this message translates to:
  /// **'Giá phải lớn hơn 0'**
  String get s0809_priceRequired;

  /// No description provided for @s0809_priceTooHigh.
  ///
  /// In vi, this message translates to:
  /// **'Giá tối đa 1.000.000.000₫'**
  String get s0809_priceTooHigh;

  /// No description provided for @s0809_saveFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu được gói, thử lại nhé'**
  String get s0809_saveFailed;

  /// No description provided for @s0809_loadError.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được gói'**
  String get s0809_loadError;

  /// No description provided for @s0401_priceRange.
  ///
  /// In vi, this message translates to:
  /// **'{min}–{max}'**
  String s0401_priceRange(String min, String max);

  /// No description provided for @s0401_weekendSub.
  ///
  /// In vi, this message translates to:
  /// **'cuối tuần {amount}'**
  String s0401_weekendSub(String amount);

  /// No description provided for @s0401_perDaySub.
  ///
  /// In vi, this message translates to:
  /// **'giá theo ngày'**
  String get s0401_perDaySub;

  /// No description provided for @s0401_continueFrom.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục · từ {amount}'**
  String s0401_continueFrom(String amount);

  /// No description provided for @s0402_weekdayPrice.
  ///
  /// In vi, this message translates to:
  /// **'Ngày thường {amount}'**
  String s0402_weekdayPrice(String amount);

  /// No description provided for @s0402_pricesFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được giá theo ngày để tính giá ngày này.'**
  String get s0402_pricesFailed;

  /// No description provided for @s0403_packageDay.
  ///
  /// In vi, this message translates to:
  /// **'Gói {name} · {day}'**
  String s0403_packageDay(String name, String day);

  /// No description provided for @s0403_dayPriceNote.
  ///
  /// In vi, this message translates to:
  /// **'Giá theo ngày chụp bạn chọn. Đổi lịch sau này vẫn giữ giá đã trả.'**
  String get s0403_dayPriceNote;

  /// No description provided for @s0402_rulePrice.
  ///
  /// In vi, this message translates to:
  /// **'{name} {amount}'**
  String s0402_rulePrice(String name, String amount);

  /// No description provided for @s0402_dayLine.
  ///
  /// In vi, this message translates to:
  /// **'{day} · {name} · {amount}'**
  String s0402_dayLine(String day, String name, String amount);

  /// No description provided for @s0403_dayReasonRule.
  ///
  /// In vi, this message translates to:
  /// **'({name})'**
  String s0403_dayReasonRule(String name);

  /// No description provided for @s0403_dayReasonUnnamed.
  ///
  /// In vi, this message translates to:
  /// **'(giá theo ngày)'**
  String get s0403_dayReasonUnnamed;

  /// No description provided for @s0301_baseRow.
  ///
  /// In vi, this message translates to:
  /// **'Giá thường'**
  String get s0301_baseRow;

  /// No description provided for @s0301_byDay.
  ///
  /// In vi, this message translates to:
  /// **'{range} · theo ngày'**
  String s0301_byDay(String range);

  /// No description provided for @s0301_priceSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bảng giá · {name}'**
  String s0301_priceSheetTitle(String name);

  /// No description provided for @s0301_priceSheetNote.
  ///
  /// In vi, this message translates to:
  /// **'Giá đúng của ngày bạn chọn hiện ở bước chọn lịch. Chưa gồm dịch vụ đi kèm.'**
  String get s0301_priceSheetNote;

  /// No description provided for @appCalendar_monthTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tháng {month} / {year}'**
  String appCalendar_monthTitle(String month, String year);

  /// No description provided for @appCalendar_dayLabel.
  ///
  /// In vi, this message translates to:
  /// **'{weekday, select, mon{Thứ Hai} tue{Thứ Ba} wed{Thứ Tư} thu{Thứ Năm} fri{Thứ Sáu} sat{Thứ Bảy} other{Chủ Nhật}} {day} tháng {month}'**
  String appCalendar_dayLabel(String weekday, String day, String month);

  /// Spoken lunar date of a calendar cell; day is 'mùng 1' for 1 to 10, else the number.
  ///
  /// In vi, this message translates to:
  /// **'{day} tháng {month} âm lịch'**
  String appCalendar_lunarDay(String day, String month);

  /// No description provided for @appCalendar_lunarEarly.
  ///
  /// In vi, this message translates to:
  /// **'mùng {day}'**
  String appCalendar_lunarEarly(String day);

  /// No description provided for @appCalendar_lunarLeapMonth.
  ///
  /// In vi, this message translates to:
  /// **'{month} nhuận'**
  String appCalendar_lunarLeapMonth(String month);

  /// No description provided for @appCalendar_choose.
  ///
  /// In vi, this message translates to:
  /// **'Chọn'**
  String get appCalendar_choose;

  /// No description provided for @s0401_partnerBy.
  ///
  /// In vi, this message translates to:
  /// **'Thực hiện bởi {name}'**
  String s0401_partnerBy(String name);

  /// No description provided for @s0401_partnerByRated.
  ///
  /// In vi, this message translates to:
  /// **'Thực hiện bởi {name} · 🍅 {pct}%'**
  String s0401_partnerByRated(String name, int pct);

  /// No description provided for @s0502_sharesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chia tiền theo bên'**
  String get s0502_sharesTitle;

  /// No description provided for @s0502_sharePhotographer.
  ///
  /// In vi, this message translates to:
  /// **'Thợ chụp / Studio'**
  String get s0502_sharePhotographer;

  /// No description provided for @s0502_shareYou.
  ///
  /// In vi, this message translates to:
  /// **'Phần của bạn'**
  String get s0502_shareYou;

  /// No description provided for @s0502_sharePartnerFallback.
  ///
  /// In vi, this message translates to:
  /// **'Đối tác'**
  String get s0502_sharePartnerFallback;

  /// No description provided for @s0502_shareActive.
  ///
  /// In vi, this message translates to:
  /// **'Đang hiệu lực'**
  String get s0502_shareActive;

  /// No description provided for @s0502_shareCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ · hoàn tiền'**
  String get s0502_shareCancelled;

  /// No description provided for @s0502_cancelPartnerLine.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ dịch vụ đối tác'**
  String get s0502_cancelPartnerLine;

  /// No description provided for @s0502_cancelPartnerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ dịch vụ của {name}?'**
  String s0502_cancelPartnerTitle(String name);

  /// No description provided for @s0502_cancelPartnerBody.
  ///
  /// In vi, this message translates to:
  /// **'Các dòng dịch vụ của đối tác này trên buổi chụp sẽ được huỷ và hoàn tiền theo chính sách. Phần của thợ chụp vẫn giữ nguyên.'**
  String get s0502_cancelPartnerBody;

  /// No description provided for @s0502_cancelPartnerConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận huỷ'**
  String get s0502_cancelPartnerConfirm;

  /// No description provided for @s0502_cancelPartnerDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ dịch vụ đối tác · hoàn {amount}'**
  String s0502_cancelPartnerDone(String amount);

  /// No description provided for @s0502_cancelPartnerDoneNoRefund.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ dịch vụ đối tác'**
  String get s0502_cancelPartnerDoneNoRefund;

  /// No description provided for @s0811_title.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ đối tác'**
  String get s0811_title;

  /// No description provided for @s0811_kindLabel.
  ///
  /// In vi, this message translates to:
  /// **'Loại dịch vụ đối tác'**
  String get s0811_kindLabel;

  /// No description provided for @s0811_headlineLabel.
  ///
  /// In vi, this message translates to:
  /// **'Giới thiệu ngắn'**
  String get s0811_headlineLabel;

  /// No description provided for @s0811_headlineHint.
  ///
  /// In vi, this message translates to:
  /// **'VD: Trang điểm cô dâu, tiệc nhẹ tại TP.HCM'**
  String get s0811_headlineHint;

  /// No description provided for @s0811_verifiedBanner.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác minh · Đang nhận đơn'**
  String get s0811_verifiedBanner;

  /// No description provided for @s0811_unverifiedBanner.
  ///
  /// In vi, this message translates to:
  /// **'Chưa nhận đơn · Hoàn tất xác minh để dịch vụ hiện với khách'**
  String get s0811_unverifiedBanner;

  /// No description provided for @s0811_verifyAction.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh ngay'**
  String get s0811_verifyAction;

  /// No description provided for @s0811_suspendedBanner.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản đối tác đang bị tạm ngưng'**
  String get s0811_suspendedBanner;

  /// No description provided for @s0811_myAddons.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ của tôi'**
  String get s0811_myAddons;

  /// No description provided for @s0811_myEarnings.
  ///
  /// In vi, this message translates to:
  /// **'Thu nhập & tài khoản nhận tiền'**
  String get s0811_myEarnings;

  /// No description provided for @s0811_invitesTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lời mời liên kết'**
  String get s0811_invitesTitle;

  /// No description provided for @s0811_activeLinksTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang liên kết'**
  String get s0811_activeLinksTitle;

  /// No description provided for @s0811_acceptInvite.
  ///
  /// In vi, this message translates to:
  /// **'Chấp nhận'**
  String get s0811_acceptInvite;

  /// No description provided for @s0811_declineInvite.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get s0811_declineInvite;

  /// No description provided for @s0811_endLink.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng liên kết'**
  String get s0811_endLink;

  /// No description provided for @s0811_endLinkTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng liên kết với {name}?'**
  String s0811_endLinkTitle(String name);

  /// No description provided for @s0811_endLinkBody.
  ///
  /// In vi, this message translates to:
  /// **'Các buổi chụp đã đặt trước đó vẫn giữ nguyên phần dịch vụ của bạn.'**
  String get s0811_endLinkBody;

  /// No description provided for @s0811_saveProfile.
  ///
  /// In vi, this message translates to:
  /// **'Lưu hồ sơ'**
  String get s0811_saveProfile;

  /// No description provided for @s0811_savedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu hồ sơ đối tác'**
  String get s0811_savedToast;

  /// No description provided for @s0811_linkAcceptedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã chấp nhận lời mời liên kết'**
  String get s0811_linkAcceptedToast;

  /// No description provided for @s0811_linkDeclinedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối lời mời liên kết'**
  String get s0811_linkDeclinedToast;

  /// No description provided for @s0811_linkEndedToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã ngừng liên kết'**
  String get s0811_linkEndedToast;

  /// No description provided for @s0811_noLinks.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có liên kết nào'**
  String get s0811_noLinks;

  /// No description provided for @s0812_title.
  ///
  /// In vi, this message translates to:
  /// **'Đối tác liên kết'**
  String get s0812_title;

  /// No description provided for @s0812_intro.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ đang bật của đối tác đã xác minh sẽ hiện cho khách khi đặt gói hoặc nhận báo giá của bạn.'**
  String get s0812_intro;

  /// No description provided for @s0812_statusActive.
  ///
  /// In vi, this message translates to:
  /// **'Đang liên kết'**
  String get s0812_statusActive;

  /// No description provided for @s0812_statusInvited.
  ///
  /// In vi, this message translates to:
  /// **'Đã mời · chờ trả lời'**
  String get s0812_statusInvited;

  /// No description provided for @s0812_emptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa liên kết đối tác nào'**
  String get s0812_emptyTitle;

  /// No description provided for @s0812_emptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Mời chuyên viên trang điểm, nhà xe hoặc bên trang phục có tài khoản riêng để khách chọn kèm gói chụp.'**
  String get s0812_emptyBody;

  /// No description provided for @s0812_inviteAction.
  ///
  /// In vi, this message translates to:
  /// **'Mời đối tác'**
  String get s0812_inviteAction;

  /// No description provided for @s0812_inviteSheetTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mời đối tác liên kết'**
  String get s0812_inviteSheetTitle;

  /// No description provided for @s0812_partnerIdLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mã đối tác (ID)'**
  String get s0812_partnerIdLabel;

  /// No description provided for @s0812_partnerIdHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập ID tài khoản đối tác'**
  String get s0812_partnerIdHint;

  /// No description provided for @s0812_sendInvite.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lời mời'**
  String get s0812_sendInvite;

  /// No description provided for @s0812_inviteSentToast.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi lời mời liên kết'**
  String get s0812_inviteSentToast;

  /// No description provided for @s0812_revokeInvite.
  ///
  /// In vi, this message translates to:
  /// **'Thu hồi lời mời'**
  String get s0812_revokeInvite;

  /// No description provided for @s0812_endLinkTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng liên kết với {name}?'**
  String s0812_endLinkTitle(String name);

  /// No description provided for @s0812_endLinkBody.
  ///
  /// In vi, this message translates to:
  /// **'Dịch vụ của đối tác này sẽ không còn hiện khi khách đặt mới với bạn.'**
  String get s0812_endLinkBody;

  /// No description provided for @s0812_errorGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác chưa thành công, thử lại sau.'**
  String get s0812_errorGeneric;

  /// No description provided for @settingsPartnerProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ đối tác dịch vụ'**
  String get settingsPartnerProfile;

  /// No description provided for @settingsPartnerProfileBody.
  ///
  /// In vi, this message translates to:
  /// **'Trang điểm, xe đưa đón, trang phục đi kèm'**
  String get settingsPartnerProfileBody;

  /// No description provided for @settingsPartnerLinks.
  ///
  /// In vi, this message translates to:
  /// **'Đối tác dịch vụ liên kết'**
  String get settingsPartnerLinks;

  /// No description provided for @settingsPartnerLinksBody.
  ///
  /// In vi, this message translates to:
  /// **'Mời và quản lý đối tác bán kèm gói chụp'**
  String get settingsPartnerLinksBody;

  /// S29.13 (be#64) list segment of S29.01.
  ///
  /// In vi, this message translates to:
  /// **'Danh sách'**
  String get s2913_list;

  /// S29.13 (be#64) map segment of S29.01 (density map).
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ'**
  String get s2913_map;

  /// S29.13 (be#64) range chip.
  ///
  /// In vi, this message translates to:
  /// **'30 ngày'**
  String get s2913_days30;

  /// S29.13 (be#64) range chip (default).
  ///
  /// In vi, this message translates to:
  /// **'90 ngày'**
  String get s2913_days90;

  /// S29.13 (be#64) range chip.
  ///
  /// In vi, this message translates to:
  /// **'1 năm'**
  String get s2913_days365;

  /// S29.13 (be#64) chip: only check-ins in the spot season.
  ///
  /// In vi, this message translates to:
  /// **'Đúng mùa'**
  String get s2913_inSeason;

  /// S29.13 (be#64) legend, low end.
  ///
  /// In vi, this message translates to:
  /// **'Ít'**
  String get s2913_legendLow;

  /// S29.13 (be#64) legend, high end.
  ///
  /// In vi, this message translates to:
  /// **'Nhiều'**
  String get s2913_legendHigh;

  /// S29.13 (be#64) pin sheet button to S29.02.
  ///
  /// In vi, this message translates to:
  /// **'Xem điểm'**
  String get s2913_openSpot;

  /// S29.13 (be#64) card when the viewport has no check-ins.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ai chụp ở khu vực này trong khoảng thời gian đã chọn'**
  String get s2913_none;

  /// S29.13 (be#64) error card (with retry).
  ///
  /// In vi, this message translates to:
  /// **'Không tải được bản đồ mật độ'**
  String get s2913_error;

  /// S29.13 (be#64) map tile attribution (required).
  ///
  /// In vi, this message translates to:
  /// **'© OpenFreeMap © OpenMapTiles © OpenStreetMap'**
  String get s2913_attr;

  /// S29.13 (be#64) my-location button label (mock aria-label).
  ///
  /// In vi, this message translates to:
  /// **'Vị trí của tôi'**
  String get s2913_myLocation;

  /// S29.13 (be#64) note when the map style or tiles cannot load (OpenFreeMap down); the counts show as a list, without attribution.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được nền bản đồ. Số lần chụp hiện dạng danh sách.'**
  String get s2913_offline;

  /// S29.13 (be#64) pin sheet line; range is the chip label ("90 ngày").
  ///
  /// In vi, this message translates to:
  /// **'{n} lần chụp trong {range}'**
  String s2913_spotCount(int n, String range);

  /// S29.12 (be#64) app bar title.
  ///
  /// In vi, this message translates to:
  /// **'Dòng thời gian'**
  String get s2912_title;

  /// S29.12 (be#64) list segment.
  ///
  /// In vi, this message translates to:
  /// **'Danh sách'**
  String get s2912_list;

  /// S29.12 (be#64) map segment.
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ'**
  String get s2912_map;

  /// S29.12 (be#64) visibility switch label (own timeline only).
  ///
  /// In vi, this message translates to:
  /// **'Cho người khác xem dòng thời gian'**
  String get s2912_visibility;

  /// S29.12 (be#64) switch caption when off (default).
  ///
  /// In vi, this message translates to:
  /// **'Chỉ mình bạn xem. Các điểm bạn chụp vẫn được tính ẩn danh vào bản đồ mật độ.'**
  String get s2912_visibilityOff;

  /// S29.12 (be#64) switch caption when on.
  ///
  /// In vi, this message translates to:
  /// **'Người khác xem được các điểm và ngày bạn đã chụp.'**
  String get s2912_visibilityOn;

  /// S29.12 (be#64) tag when the check-in month is in the spot's season; never a season name.
  ///
  /// In vi, this message translates to:
  /// **'Đúng mùa'**
  String get s2912_inSeason;

  /// S29.12 (be#64) sub line of a check-in from an approved handover (no photo).
  ///
  /// In vi, this message translates to:
  /// **'Buổi chụp có thợ'**
  String get s2912_handover;

  /// S29.12 (be#64) check-ins in a month heading.
  ///
  /// In vi, this message translates to:
  /// **'{n} lần'**
  String s2912_monthCount(int n);

  /// S29.12 (be#64) empty state of my timeline (exact copy).
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa có điểm chụp nào. Đăng bài gắn điểm để bắt đầu.'**
  String get s2912_empty;

  /// S29.12 (be#64) empty state button to S10.01.
  ///
  /// In vi, this message translates to:
  /// **'Đăng bài'**
  String get s2912_emptyCta;

  /// S29.12 (be#64) another user's timeline answered not_found.
  ///
  /// In vi, this message translates to:
  /// **'Dòng thời gian này không công khai.'**
  String get s2912_private;

  /// S29.12 (be#64) map view note when more than the newest n check-ins exist.
  ///
  /// In vi, this message translates to:
  /// **'Hiện {n} lần chụp gần nhất'**
  String s2912_mapCap(int n);

  /// S29.12 (be#64) SnackBar when the visibility could not be saved; the switch goes back.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu được. Thử lại sau.'**
  String get s2912_saveFailed;

  /// S29.12 (be#64) entry row on S09.01 and section title on S03.01.
  ///
  /// In vi, this message translates to:
  /// **'Dòng thời gian chụp'**
  String get s2912_entry;

  /// S29.12 (be#64) S03.01 section line: the newest check-in.
  ///
  /// In vi, this message translates to:
  /// **'Gần nhất: {spot} · {date}'**
  String s2912_entryLatest(String spot, String date);

  /// S29.12 (be#64) another user's public timeline with no check-ins.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có điểm chụp nào.'**
  String get s2912_emptyOther;

  /// S29.12 (be#64) error card (with retry).
  ///
  /// In vi, this message translates to:
  /// **'Không tải được dòng thời gian'**
  String get s2912_error;

  /// S29.12 (be#64) row sub line, date as dd/MM/yyyy in Vietnam time.
  ///
  /// In vi, this message translates to:
  /// **'{date} · {city}'**
  String s2912_dateCity(String date, String city);

  /// S29.12 (be#64) map sheet heading.
  ///
  /// In vi, this message translates to:
  /// **'{n} lần chụp · {spots} điểm'**
  String s2912_mapSummary(int n, int spots);

  /// S29.12 (be#64) map sheet row of a spot visited more than once.
  ///
  /// In vi, this message translates to:
  /// **'{n} lần · gần nhất {date}'**
  String s2912_visits(int n, String date);

  /// S29.12 (be#64) visit count on a map pin of a revisited spot.
  ///
  /// In vi, this message translates to:
  /// **'×{n}'**
  String s2912_pinCount(int n);

  /// S29.12 (be#64) screen reader label of the map view (mock aria-label).
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ các điểm đã chụp, nối theo thứ tự thời gian'**
  String get s2912_mapLabel;

  /// S29.12 (be#64) screen reader label of a map pin.
  ///
  /// In vi, this message translates to:
  /// **'{order}. {spot}, {n} lần'**
  String s2912_pinLabel(int order, String spot, int n);

  /// S29.12 (be#64) empty state of a customer's own timeline (check-ins come from approved handovers).
  ///
  /// In vi, this message translates to:
  /// **'Mỗi buổi chụp đã nhận ảnh sẽ hiện ở đây.'**
  String get s2912_emptyCustomer;

  /// S29.12 (be#64) customer empty state button to the Action tab (find a photographer).
  ///
  /// In vi, this message translates to:
  /// **'Tìm thợ ảnh'**
  String get s2912_findPhotographer;

  /// Scene map attribution line, base map only (S29 viewpoints maps).
  ///
  /// In vi, this message translates to:
  /// **'© OpenStreetMap'**
  String get mapCreditShort;

  /// Scene map attribution line with the tile host.
  ///
  /// In vi, this message translates to:
  /// **'© OpenStreetMap · OpenFreeMap'**
  String get mapCreditBase;

  /// Scene map attribution line when hillshade (elevation tiles) is drawn.
  ///
  /// In vi, this message translates to:
  /// **'© OpenStreetMap · OpenFreeMap · độ cao Terrarium'**
  String get mapCreditTerrain;

  /// Full map credits shown in the sheet that opens from the attribution line.
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ © OpenStreetMap contributors, nền OpenFreeMap'**
  String get mapCreditFull;

  /// Line in the full map credits when the build draws its own 3D buildings (MAP_3D_URL).
  ///
  /// In vi, this message translates to:
  /// **'Nhà và cây 3D: OpenStreetMap contributors, Overture Maps Foundation, Google Open Buildings 2.5D Temporal (CC BY 4.0)'**
  String get mapCreditBuildings;

  /// S29.02 (#362) title of the viewpoints block.
  ///
  /// In vi, this message translates to:
  /// **'Chỗ đứng chụp đẹp'**
  String get s2902_vpTitle;

  /// S29.02 (be#175) title of the map block when the spot has a border or a path but no viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ địa điểm'**
  String get s2902_shapeTitle;

  /// S29.02 (be#175) screen reader label of that map.
  ///
  /// In vi, this message translates to:
  /// **'Mở bản đồ địa điểm'**
  String get s2902_shapeMapLabel;

  /// S29.02 (#362) link in the block title, opens the map S29.07.
  ///
  /// In vi, this message translates to:
  /// **'{n} chỗ'**
  String s2902_vpCount(int n);

  /// S29.02 (#362) small button on the mini map.
  ///
  /// In vi, this message translates to:
  /// **'Xem bản đồ'**
  String get s2902_vpOpenMap;

  /// S29.02 (#362) screen reader label of the mini map.
  ///
  /// In vi, this message translates to:
  /// **'Mở bản đồ chỗ đứng'**
  String get s2902_vpMapLabel;

  /// S29.02 (#362) viewpoint card line outdoors.
  ///
  /// In vi, this message translates to:
  /// **'{elevation} · {time}'**
  String s2902_vpCardOutdoor(String elevation, String time);

  /// S29.02 (#362) viewpoint card line indoors.
  ///
  /// In vi, this message translates to:
  /// **'{floor} · {time}'**
  String s2902_vpCardFloor(String floor, String time);

  /// Best time of a viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Bình minh'**
  String get vpBestTime_sunrise;

  /// Best time of a viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Sáng'**
  String get vpBestTime_morning;

  /// Best time of a viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Trưa'**
  String get vpBestTime_noon;

  /// Best time of a viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Chiều'**
  String get vpBestTime_afternoon;

  /// Best time of a viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Hoàng hôn'**
  String get vpBestTime_sunset;

  /// Best time of a viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Tối'**
  String get vpBestTime_night;

  /// Shooting direction (8 points).
  ///
  /// In vi, this message translates to:
  /// **'Bắc'**
  String get vpHeading_n;

  /// Shooting direction (8 points).
  ///
  /// In vi, this message translates to:
  /// **'Đông bắc'**
  String get vpHeading_ne;

  /// Shooting direction (8 points).
  ///
  /// In vi, this message translates to:
  /// **'Đông'**
  String get vpHeading_e;

  /// Shooting direction (8 points).
  ///
  /// In vi, this message translates to:
  /// **'Đông nam'**
  String get vpHeading_se;

  /// Shooting direction (8 points).
  ///
  /// In vi, this message translates to:
  /// **'Nam'**
  String get vpHeading_s;

  /// Shooting direction (8 points).
  ///
  /// In vi, this message translates to:
  /// **'Tây nam'**
  String get vpHeading_sw;

  /// Shooting direction (8 points).
  ///
  /// In vi, this message translates to:
  /// **'Tây'**
  String get vpHeading_w;

  /// Shooting direction (8 points).
  ///
  /// In vi, this message translates to:
  /// **'Tây bắc'**
  String get vpHeading_nw;

  /// Best months of a viewpoint, e.g. Tháng 1–4.
  ///
  /// In vi, this message translates to:
  /// **'Tháng {list}'**
  String vpMonths(String list);

  /// S29.07 (#362) top bar, next to the spot name.
  ///
  /// In vi, this message translates to:
  /// **'· {n} chỗ đứng'**
  String s2907_count(int n);

  /// S29.07 top bar on a floored spot.
  ///
  /// In vi, this message translates to:
  /// **'· {floor}'**
  String s2907_floorTitle(String floor);

  /// S29.07 chip and floor rail entry showing everything.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get s2907_all;

  /// S29.07 list sheet header.
  ///
  /// In vi, this message translates to:
  /// **'{n} chỗ đứng'**
  String s2907_sheetCount(int n);

  /// S29.07 elevation range of the list.
  ///
  /// In vi, this message translates to:
  /// **'{min}–{max} m'**
  String s2907_range(String min, String max);

  /// S29.07 sheet header for the selected floor.
  ///
  /// In vi, this message translates to:
  /// **'{floor} · {n} chỗ đứng'**
  String s2907_floorCount(String floor, int n);

  /// S29.07 sheet header: viewpoints of the whole building.
  ///
  /// In vi, this message translates to:
  /// **'{n} chỗ ở cả toà'**
  String s2907_buildingCount(int n);

  /// S29.07 sort chip.
  ///
  /// In vi, this message translates to:
  /// **'Cao nhất'**
  String get s2907_sortHighest;

  /// S29.07 sort chip (needs location).
  ///
  /// In vi, this message translates to:
  /// **'Gần tôi'**
  String get s2907_sortNear;

  /// S29.07 sort chip (best time matches now).
  ///
  /// In vi, this message translates to:
  /// **'Đẹp lúc này'**
  String get s2907_sortNow;

  /// S29.07 strip when the list comes from the device copy.
  ///
  /// In vi, this message translates to:
  /// **'Đang ngoại tuyến'**
  String get s2907_offline;

  /// S29.07 3D button label.
  ///
  /// In vi, this message translates to:
  /// **'Xem 3D'**
  String get s2907_tilt;

  /// S29.07 (be#175) chip that shows or hides the walking paths.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi bộ'**
  String get s2907_paths;

  /// S29.07 (be#175) map button framing the whole spot again.
  ///
  /// In vi, this message translates to:
  /// **'Về toàn cảnh địa điểm'**
  String get s2907_recenter;

  /// S29.07 row line of an outdoor viewpoint on a floored spot.
  ///
  /// In vi, this message translates to:
  /// **'Không thuộc tầng nào'**
  String get s2907_noFloor;

  /// S29.07 shown when the spot has no approved viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Điểm này chưa có chỗ đứng nào'**
  String get s2907_empty;

  /// S29.07 floor rail label.
  ///
  /// In vi, this message translates to:
  /// **'Chọn tầng'**
  String get s2907_rail;

  /// S29.07 zone chips label.
  ///
  /// In vi, this message translates to:
  /// **'Lọc theo khu'**
  String get s2907_zoneFilter;

  /// S29.07 map button centring on the device position.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí của tôi'**
  String get s2907_myLocation;

  /// S29.02-directions sheet title.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ đường tới {name}'**
  String s2902_dirTitle(String name);

  /// S29.02-directions: guide on S29.07.
  ///
  /// In vi, this message translates to:
  /// **'Dẫn đường trong app'**
  String get s2902_dirInApp;

  /// S29.02-directions: when to pick the app.
  ///
  /// In vi, this message translates to:
  /// **'Hợp khi bạn đã ở gần, đi bộ quanh điểm chụp'**
  String get s2902_dirInAppHint;

  /// S29.02-directions and S29.07-nav-far: open Google Maps.
  ///
  /// In vi, this message translates to:
  /// **'Mở Google Maps'**
  String get s2902_dirMaps;

  /// S29.02-directions: when to pick Google Maps.
  ///
  /// In vi, this message translates to:
  /// **'Hợp khi còn xa, đi xe tới nơi'**
  String get s2902_dirMapsHint;

  /// S29.07-nav title, and the button that starts it.
  ///
  /// In vi, this message translates to:
  /// **'Dẫn đường'**
  String get s2907_nav;

  /// S29.07-nav close button label.
  ///
  /// In vi, this message translates to:
  /// **'Đóng, dừng dẫn đường'**
  String get s2907_navClose;

  /// S29.07-nav button.
  ///
  /// In vi, this message translates to:
  /// **'Dừng dẫn đường'**
  String get s2907_navStop;

  /// S29.07-nav button opening Google Maps to the target.
  ///
  /// In vi, this message translates to:
  /// **'Google Maps'**
  String get s2907_navMaps;

  /// S29.07-nav-far.
  ///
  /// In vi, this message translates to:
  /// **'Bạn còn ở xa. Đi bằng Google Maps, tới gần thì mở lại dẫn đường trong app.'**
  String get s2907_navFar;

  /// S29.07-nav line: the 8-point direction and s2907_navPath or s2907_navStraight.
  ///
  /// In vi, this message translates to:
  /// **'Hướng {direction} · {how}'**
  String s2907_navToward(String direction, String how);

  /// S29.07-nav: the distance follows the spot's walking path.
  ///
  /// In vi, this message translates to:
  /// **'theo đường đi bộ'**
  String get s2907_navPath;

  /// S29.07-nav: the distance is the straight line.
  ///
  /// In vi, this message translates to:
  /// **'theo đường chim bay'**
  String get s2907_navStraight;

  /// S29.07-nav while only approximate location is allowed.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí gần đúng'**
  String get s2907_navCoarse;

  /// S29.07-nav before the first position.
  ///
  /// In vi, this message translates to:
  /// **'Đang tìm vị trí của bạn'**
  String get s2907_navWaiting;

  /// S29.07-nav, read by a screen reader.
  ///
  /// In vi, this message translates to:
  /// **'Còn {distance}'**
  String s2907_navLeft(String distance);

  /// S29.07-nav, read by a screen reader.
  ///
  /// In vi, this message translates to:
  /// **'Còn {distance}, hướng {direction}'**
  String s2907_navLeftToward(String distance, String direction);

  /// S29.07-nav, a distance read by a screen reader.
  ///
  /// In vi, this message translates to:
  /// **'{n} mét'**
  String s2907_metres(String n);

  /// S29.07-nav, a distance read by a screen reader.
  ///
  /// In vi, this message translates to:
  /// **'{n} ki-lô-mét'**
  String s2907_kilometres(String n);

  /// S29.07-arrived.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã đến {name}'**
  String s2907_arrived(String name);

  /// S29.07-arrived.
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ vẫn hiện vị trí để bạn đi quanh.'**
  String get s2907_arrivedHint;

  /// S29.07-arrived primary button: back to S29.07-live.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get s2907_arrivedDone;

  /// S29.07-arrived button: the viewpoint sheet S29.08.
  ///
  /// In vi, this message translates to:
  /// **'Xem chỗ đứng'**
  String get s2907_arrivedView;

  /// S29.07-live: from the user to the spot.
  ///
  /// In vi, this message translates to:
  /// **'Cách bạn {distance} · hướng {direction}'**
  String s2907_away(String distance, String direction);

  /// S29.07-live while only approximate location is allowed.
  ///
  /// In vi, this message translates to:
  /// **'Cách bạn {distance} · vị trí gần đúng'**
  String s2907_awayCoarse(String distance);

  /// S29.07-bare: the spot has no border, path or viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có lối đi và chỗ đứng. Vòng tròn là khu vực gần đúng.'**
  String get s2907_bare;

  /// S29.08 tile label of an outdoor viewpoint's elevation.
  ///
  /// In vi, this message translates to:
  /// **'Độ cao'**
  String get s2908_elevation;

  /// S29.08 tile label of the shooting direction.
  ///
  /// In vi, this message translates to:
  /// **'Hướng chụp'**
  String get s2908_heading;

  /// S29.08 tile label of the first best time.
  ///
  /// In vi, this message translates to:
  /// **'Giờ đẹp'**
  String get s2908_bestTime;

  /// S29.08 tile label of an indoor viewpoint's floor.
  ///
  /// In vi, this message translates to:
  /// **'Tầng'**
  String get s2908_floor;

  /// S29.08 chip when the viewpoint needs an entry ticket.
  ///
  /// In vi, this message translates to:
  /// **'Cần vé vào cổng'**
  String get s2908_ticket;

  /// S29.08 secondary button: walking route or the device maps app.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi'**
  String get s2908_path;

  /// S29.08 primary button back to the S29.02 providers.
  ///
  /// In vi, this message translates to:
  /// **'Tìm thợ chụp ở đây'**
  String get s2908_findProviders;

  /// S29.08 badge on the photo grid when there are more photos.
  ///
  /// In vi, this message translates to:
  /// **'+{n}'**
  String s2908_morePhotos(int n);

  /// S29.08 full-screen photo pager counter.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh {i}/{n}'**
  String s2908_photoCount(int i, int n);

  /// S29.08 share action tooltip (copies the link).
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ chỗ đứng'**
  String get s2908_share;

  /// S29.08-route title.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi tới chỗ đứng'**
  String get s2908_routeTitle;

  /// S29.08-route tile label.
  ///
  /// In vi, this message translates to:
  /// **'Quãng đường'**
  String get s2908_distance;

  /// S29.08-route tile label.
  ///
  /// In vi, this message translates to:
  /// **'Lên dốc'**
  String get s2908_ascent;

  /// S29.08-route tile label.
  ///
  /// In vi, this message translates to:
  /// **'Đi bộ'**
  String get s2908_walk;

  /// S29.08-route estimated walking time.
  ///
  /// In vi, this message translates to:
  /// **'≈ {n} phút'**
  String s2908_walkMinutes(int n);

  /// S29.08-route chart label at the highest sample.
  ///
  /// In vi, this message translates to:
  /// **'cao nhất {m}'**
  String s2908_highest(String m);

  /// S29.08-route start pin label.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {m}'**
  String s2908_start(String name, String m);

  /// S29.08-route chart accessibility label.
  ///
  /// In vi, this message translates to:
  /// **'Mặt cắt độ cao: từ {start} lên cao nhất {max}, tới {end}'**
  String s2908_profileLabel(String start, String max, String end);

  /// S29.08-route shown when the viewpoint has no path.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có đường đi tới chỗ đứng này'**
  String get s2908_noPath;

  /// S29.07 (#362) badge on the map for staff.
  ///
  /// In vi, this message translates to:
  /// **'Nội bộ'**
  String get s2907_internal;

  /// S29.07 (#362) top bar count in internal mode.
  ///
  /// In vi, this message translates to:
  /// **'· {approved} đã duyệt · {drafts} nháp'**
  String s2907_internalCount(int approved, int drafts);

  /// S29.07 (#362) internal draft pin label.
  ///
  /// In vi, this message translates to:
  /// **'Nháp · {name}'**
  String s2907_draftPin(String name);

  /// S29.07 (#362) internal pin of a submitted viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Chờ duyệt'**
  String get s2907_pendingPin;

  /// S29.07 (#362) offline queue strip title.
  ///
  /// In vi, this message translates to:
  /// **'{n} chỗ đứng chờ mạng'**
  String s2907_queueTitle(int n);

  /// S29.07 (#362) offline queue strip subtitle.
  ///
  /// In vi, this message translates to:
  /// **'Tự gửi khi có mạng'**
  String get s2907_queueSub;

  /// S29.07 (#362) offline queue strip action.
  ///
  /// In vi, this message translates to:
  /// **'Xem'**
  String get s2907_queueView;

  /// S29.07 (#362) internal primary button.
  ///
  /// In vi, this message translates to:
  /// **'Thêm chỗ đứng'**
  String get s2907_add;

  /// S29.02 (#362) collector button in the viewpoints block header.
  ///
  /// In vi, this message translates to:
  /// **'+ Thêm'**
  String get s2902_vpAdd;

  /// Hồ sơ row (#362) for creator or admin.
  ///
  /// In vi, this message translates to:
  /// **'Công cụ nội bộ · Chỗ đứng chụp'**
  String get profileInternalViewpoints;

  /// Hồ sơ row (#362) subtitle for staff.
  ///
  /// In vi, this message translates to:
  /// **'Thu thập và duyệt chỗ đứng'**
  String get profileInternalSub;

  /// Hồ sơ row (#362) subtitle when the TOTP code is needed.
  ///
  /// In vi, this message translates to:
  /// **'Xác thực hai bước để mở'**
  String get profileInternalNeedsTotp;

  /// Hồ sơ row (#362) subtitle when TOTP is not enrolled.
  ///
  /// In vi, this message translates to:
  /// **'Bật xác thực hai bước trên trang quản trị để mở'**
  String get profileInternalEnrolTotp;

  /// Hồ sơ row (#362) subtitle when the role was removed but items are queued.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản không còn quyền gửi'**
  String get profileInternalRevoked;

  /// Second factor sheet title.
  ///
  /// In vi, this message translates to:
  /// **'Xác thực hai bước'**
  String get totpTitle;

  /// Second factor sheet body.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã 6 số trong ứng dụng xác thực.'**
  String get totpBody;

  /// Second factor sheet button.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get totpConfirm;

  /// Second factor sheet wrong code.
  ///
  /// In vi, this message translates to:
  /// **'Mã không đúng'**
  String get totpWrong;

  /// S29.07 (#362) screen reader label of the internal list button.
  ///
  /// In vi, this message translates to:
  /// **'Chỗ đứng của tôi'**
  String get s2907_myList;

  /// S29.09 (#362) top bar, new viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Thêm chỗ đứng'**
  String get s2909_title;

  /// S29.09 top bar when editing a viewpoint.
  ///
  /// In vi, this message translates to:
  /// **'Sửa chỗ đứng'**
  String get s2909_editTitle;

  /// S29.09 step 0 title when opened outside a spot.
  ///
  /// In vi, this message translates to:
  /// **'Chọn điểm chụp'**
  String get s2909_pickSpot;

  /// S29.09 step 0 search field hint (new copy, D17).
  ///
  /// In vi, this message translates to:
  /// **'Tìm điểm chụp'**
  String get s2909_searchSpot;

  /// S29.09 green chip, accuracy 15 m or better.
  ///
  /// In vi, this message translates to:
  /// **'GPS ±{n} m'**
  String s2909_gpsGood(int n);

  /// S29.09 orange chip, accuracy worse than 15 m.
  ///
  /// In vi, this message translates to:
  /// **'GPS ±{n} m · kéo bản đồ để đặt đúng chỗ'**
  String s2909_gpsWeak(int n);

  /// S29.09 range chip, inside the spot radius + 300 m.
  ///
  /// In vi, this message translates to:
  /// **'Trong phạm vi {spot}'**
  String s2909_inRange(String spot);

  /// S29.09 red range chip: cannot be sent.
  ///
  /// In vi, this message translates to:
  /// **'Ngoài phạm vi {spot}'**
  String s2909_outRange(String spot);

  /// S29.09 zone chip (tap to change).
  ///
  /// In vi, this message translates to:
  /// **'Khu: {zone}'**
  String s2909_zone(String zone);

  /// S29.09 floor chip on a floored spot (tap to change).
  ///
  /// In vi, this message translates to:
  /// **'Tầng: {floor}'**
  String s2909_floor(String floor);

  /// S29.09 elevation preview chip (the server looks it up and stores it).
  ///
  /// In vi, this message translates to:
  /// **'≈ {m}'**
  String s2909_elev(String m);

  /// S29.09 shooting direction chip (tap to take it again).
  ///
  /// In vi, this message translates to:
  /// **'Hướng {deg}° · {dir}'**
  String s2909_heading(int deg, String dir);

  /// S29.09 map label of the nearest approved viewpoint within 30 m.
  ///
  /// In vi, this message translates to:
  /// **'Đã có · {m} m'**
  String s2909_existing(int m);

  /// S29.09 duplicate warning (the name is shown in bold).
  ///
  /// In vi, this message translates to:
  /// **'Có chỗ đứng đã duyệt cách {m} m: {name}. Thêm nếu đây là góc khác.'**
  String s2909_duplicate(int m, String name);

  /// S29.09 photo strip title.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh'**
  String get s2909_photos;

  /// S29.09 photo counter.
  ///
  /// In vi, this message translates to:
  /// **'{n}/6'**
  String s2909_photoCount(int n);

  /// S29.09 add photo tile.
  ///
  /// In vi, this message translates to:
  /// **'Chụp thêm'**
  String get s2909_addPhoto;

  /// S29.09 add photo sheet: camera.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ảnh'**
  String get s2909_camera;

  /// S29.09 add photo sheet: gallery.
  ///
  /// In vi, this message translates to:
  /// **'Chọn từ thư viện'**
  String get s2909_gallery;

  /// S29.09 photo EXIF position more than 100 m from the pin.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh này chụp cách ghim {m} m. Vẫn dùng ảnh này?'**
  String s2909_exifAsk(int m);

  /// S29.09 EXIF question, keep the photo.
  ///
  /// In vi, this message translates to:
  /// **'Vẫn dùng'**
  String get s2909_exifKeep;

  /// S29.09 EXIF question, drop the photo.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ảnh'**
  String get s2909_exifDrop;

  /// S29.09 a photo that cannot be read or stays above 12 MB (new copy, D17).
  ///
  /// In vi, this message translates to:
  /// **'Không dùng được ảnh này. Chọn ảnh khác.'**
  String get s2909_photoFailed;

  /// S29.09 name field.
  ///
  /// In vi, this message translates to:
  /// **'Tên chỗ đứng'**
  String get s2909_name;

  /// S29.09 description field.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả'**
  String get s2909_description;

  /// S29.09 best times label.
  ///
  /// In vi, this message translates to:
  /// **'Giờ đẹp'**
  String get s2909_bestTimes;

  /// S29.09 best months label.
  ///
  /// In vi, this message translates to:
  /// **'Tháng đẹp'**
  String get s2909_months;

  /// S29.09 best months hint.
  ///
  /// In vi, this message translates to:
  /// **'· bỏ trống là cả năm'**
  String get s2909_monthsHint;

  /// S29.09 ticket switch.
  ///
  /// In vi, this message translates to:
  /// **'Cần vé vào cổng'**
  String get s2909_ticket;

  /// S29.09 access note field.
  ///
  /// In vi, this message translates to:
  /// **'Lối đi · không bắt buộc'**
  String get s2909_access;

  /// S29.09 access note hint.
  ///
  /// In vi, this message translates to:
  /// **'VD: đi qua cổng hầm rượu Debay'**
  String get s2909_accessHint;

  /// S29.09 privacy line, always shown.
  ///
  /// In vi, this message translates to:
  /// **'Tránh chụp rõ mặt người khác. Khách chỉ thấy sau khi admin duyệt.'**
  String get s2909_privacy;

  /// S29.09 secondary button.
  ///
  /// In vi, this message translates to:
  /// **'Lưu nháp'**
  String get s2909_saveDraft;

  /// S29.09 primary button.
  ///
  /// In vi, this message translates to:
  /// **'Gửi duyệt'**
  String get s2909_submit;

  /// S29.09 toast: reached the server at once.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi duyệt'**
  String get s2909_sent;

  /// S29.09 toast: kept in the offline queue.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu, sẽ gửi khi có mạng'**
  String get s2909_queued;

  /// S29.09 toast: a draft reached the server (new copy, D17).
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu nháp'**
  String get s2909_draftSaved;

  /// S29.09 toast: a draft kept on the device only (new copy, D17).
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu nháp trên máy, chưa gửi'**
  String get s2909_savedLocal;

  /// S29.09 toast: an admin edit before approval (new copy, D17).
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu thay đổi'**
  String get s2909_updated;

  /// S29.09 hint when the OS only gives approximate location (iOS Precise Location off, Android Approximate) even after asking.
  ///
  /// In vi, this message translates to:
  /// **'Máy chỉ cho vị trí gần đúng. Bật “Vị trí chính xác” cho DartBooking trong Cài đặt, hoặc kéo bản đồ để đặt đúng chỗ đứng.'**
  String get s2909_reducedAccuracy;

  /// S29.09 an item the sync engine may be sending cannot be edited (new copy, D17).
  ///
  /// In vi, this message translates to:
  /// **'Chỗ đứng này đang được gửi. Đợi gửi xong rồi sửa.'**
  String get s2909_locked;

  /// S29.09 the spot or the viewpoint could not be loaded (new copy, D17).
  ///
  /// In vi, this message translates to:
  /// **'Không mở được điểm chụp này'**
  String get s2909_loadFailed;

  /// S29.09 back button label.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get s2909_back;

  /// S29.09 remove-photo button label.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ảnh này'**
  String get s2909_removePhoto;

  /// S29.09 name error.
  ///
  /// In vi, this message translates to:
  /// **'Tên từ 2 đến 80 ký tự.'**
  String get s2909_errName;

  /// S29.09 description error.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả tối đa 500 ký tự.'**
  String get s2909_errDescription;

  /// S29.09 access note error.
  ///
  /// In vi, this message translates to:
  /// **'Lối đi tối đa 200 ký tự.'**
  String get s2909_errAccess;

  /// S29.09 contact detail in a text field.
  ///
  /// In vi, this message translates to:
  /// **'Không ghi số điện thoại, email, link hay Zalo.'**
  String get s2909_errContact;

  /// S29.09 no photo.
  ///
  /// In vi, this message translates to:
  /// **'Cần ít nhất 1 ảnh.'**
  String get s2909_errPhotos;

  /// S29.09 seventh photo.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa 6 ảnh.'**
  String get s2909_errMaxPhotos;

  /// S29.09 unknown floor.
  ///
  /// In vi, this message translates to:
  /// **'Tầng không thuộc điểm này.'**
  String get s2909_errFloor;

  /// S29.09 unknown zone.
  ///
  /// In vi, this message translates to:
  /// **'Khu không thuộc điểm này.'**
  String get s2909_errZone;

  /// S29.10 (#362) title.
  ///
  /// In vi, this message translates to:
  /// **'Chỗ đứng chụp'**
  String get s2910_title;

  /// S29.10 (#362) tab.
  ///
  /// In vi, this message translates to:
  /// **'Của tôi'**
  String get s2910_mine;

  /// S29.10 (#362) admin tab with the count.
  ///
  /// In vi, this message translates to:
  /// **'Chờ duyệt · {n}'**
  String s2910_pending(int n);

  /// S29.10 (#362) admin tab while the count loads.
  ///
  /// In vi, this message translates to:
  /// **'Chờ duyệt'**
  String get s2910_pendingTab;

  /// S29.10 (#362) empty review tab.
  ///
  /// In vi, this message translates to:
  /// **'Không còn chỗ đứng chờ duyệt.'**
  String get s2910_reviewEmpty;

  /// S29.10 (#362) own submitted row an admin cannot review.
  ///
  /// In vi, this message translates to:
  /// **'Của bạn, cần admin khác duyệt'**
  String get s2910_ownBlocked;

  /// S29.10 (#362) queue banner title.
  ///
  /// In vi, this message translates to:
  /// **'{n} chỗ đứng chờ mạng'**
  String s2910_queueTitle(int n);

  /// S29.10 (#362) queue banner sub.
  ///
  /// In vi, this message translates to:
  /// **'Giữ app mở để gửi; ảnh đã nằm trên máy.'**
  String get s2910_queueSub;

  /// S29.10 (#362) queue banner action.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại'**
  String get s2910_retry;

  /// S29.10 (#362) queued row, photos step.
  ///
  /// In vi, this message translates to:
  /// **'ảnh {i}/{n} đã tải'**
  String s2910_stepPhotos(int i, int n);

  /// S29.10 (#362) queued row, create step.
  ///
  /// In vi, this message translates to:
  /// **'đang tạo'**
  String get s2910_stepCreate;

  /// S29.10 (#362) queued row, submit step.
  ///
  /// In vi, this message translates to:
  /// **'đang gửi'**
  String get s2910_stepSubmit;

  /// S29.10 (#362) submitted row.
  ///
  /// In vi, this message translates to:
  /// **'gửi {time}'**
  String s2910_sentAt(String time);

  /// S29.10 (#362) approved row.
  ///
  /// In vi, this message translates to:
  /// **'duyệt {date}'**
  String s2910_approvedAt(String date);

  /// S29.10 (#362) yesterday.
  ///
  /// In vi, this message translates to:
  /// **'hôm qua'**
  String get s2910_yesterday;

  /// S29.10 (#362) submit waits for the server to process photos.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ xử lý ảnh'**
  String get s2910_waitingPhotos;

  /// S29.10 (#362) status chip.
  ///
  /// In vi, this message translates to:
  /// **'Chờ mạng'**
  String get s2910_statusQueued;

  /// S29.10 (#362) status chip.
  ///
  /// In vi, this message translates to:
  /// **'Nháp'**
  String get s2910_statusDraft;

  /// S29.10 (#362) status chip.
  ///
  /// In vi, this message translates to:
  /// **'Chờ duyệt'**
  String get s2910_statusSubmitted;

  /// S29.10 (#362) status chip.
  ///
  /// In vi, this message translates to:
  /// **'Bị từ chối'**
  String get s2910_statusRejected;

  /// S29.10 (#362) status chip.
  ///
  /// In vi, this message translates to:
  /// **'Đã duyệt'**
  String get s2910_statusApproved;

  /// S29.10 (#362) status chip.
  ///
  /// In vi, this message translates to:
  /// **'Đã gỡ'**
  String get s2910_statusArchived;

  /// S29.10 (#362) status chip of a queued item the server refused.
  ///
  /// In vi, this message translates to:
  /// **'Cần sửa'**
  String get s2910_statusNeedsFix;

  /// S29.10 (#362) rejected row action.
  ///
  /// In vi, this message translates to:
  /// **'Sửa và gửi lại'**
  String get s2910_fixResubmit;

  /// S29.10 (#362) needs-fix row action.
  ///
  /// In vi, this message translates to:
  /// **'Sửa'**
  String get s2910_fix;

  /// S29.10 (#362) queue paused, signed out.
  ///
  /// In vi, this message translates to:
  /// **'Cần đăng nhập lại để gửi'**
  String get s2910_pausedAuth;

  /// S29.10 (#362) queue paused, step-up.
  ///
  /// In vi, this message translates to:
  /// **'Cần xác thực hai bước'**
  String get s2910_pausedMfa;

  /// S29.10 (#362) queue paused, role lost.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản không còn quyền gửi'**
  String get s2910_forbidden;

  /// S29.10 (#362) queue row menu.
  ///
  /// In vi, this message translates to:
  /// **'Xoá khỏi máy'**
  String get s2910_delete;

  /// S29.10 (#362) confirm sheet.
  ///
  /// In vi, this message translates to:
  /// **'Bản này chưa được gửi. Xoá khỏi máy?'**
  String get s2910_deleteConfirm;

  /// S29.10 (#362) confirm sheet when the item already created its draft on the server.
  ///
  /// In vi, this message translates to:
  /// **'Bản nháp đã có trên máy chủ và vẫn còn ở đó. Xoá khỏi máy?'**
  String get s2910_deleteConfirmServer;

  /// S29.10 (#362) confirm sheet keep button.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get s2910_keep;

  /// S29.10 (#362) row menu label.
  ///
  /// In vi, this message translates to:
  /// **'Tuỳ chọn'**
  String get s2910_menu;

  /// S29.10 (#362) needs-fix, version conflict.
  ///
  /// In vi, this message translates to:
  /// **'Chỗ đứng đã được sửa ở nơi khác.'**
  String get s2910_errConflict;

  /// S29.10 (#362) needs-fix, row gone or locked.
  ///
  /// In vi, this message translates to:
  /// **'Chỗ đứng này không còn sửa được.'**
  String get s2910_errGone;

  /// S29.10 (#362) needs-fix, other server refusal.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ không nhận nội dung này.'**
  String get s2910_errGeneric;

  /// S29.11 (#362) review screen title.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt chỗ đứng'**
  String get s2911_title;

  /// S29.11 position in the review walk.
  ///
  /// In vi, this message translates to:
  /// **'{i}/{n}'**
  String s2911_counter(int i, int n);

  /// S29.11 sender line.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {role} · gửi {time} · {spot}'**
  String s2911_sender(String name, String role, String time, String spot);

  /// S29.11 sender role.
  ///
  /// In vi, this message translates to:
  /// **'Creator'**
  String get s2911_roleCreator;

  /// S29.11 sender role.
  ///
  /// In vi, this message translates to:
  /// **'Admin'**
  String get s2911_roleAdmin;

  /// S29.11 GPS accuracy chip on the mini map.
  ///
  /// In vi, this message translates to:
  /// **'GPS ±{n} m'**
  String s2911_gps(int n);

  /// S29.11 green range chip.
  ///
  /// In vi, this message translates to:
  /// **'Trong phạm vi'**
  String get s2911_inRange;

  /// S29.11 red range chip.
  ///
  /// In vi, this message translates to:
  /// **'Ngoài phạm vi'**
  String get s2911_outRange;

  /// S29.11 zone chip.
  ///
  /// In vi, this message translates to:
  /// **'Khu: {zone}'**
  String s2911_zone(String zone);

  /// S29.11 floor chip.
  ///
  /// In vi, this message translates to:
  /// **'Tầng: {floor}'**
  String s2911_floor(String floor);

  /// S29.11 photo count chip.
  ///
  /// In vi, this message translates to:
  /// **'{n} ảnh'**
  String s2911_photoCount(int n);

  /// S29.11 chip when the server has no elevation.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có độ cao'**
  String get s2911_noElevation;

  /// S29.11 orange duplicate warning (<= 30 m).
  ///
  /// In vi, this message translates to:
  /// **'Cách chỗ đứng đã duyệt \"{name}\" {n} m, có thể trùng.'**
  String s2911_duplicate(String name, int n);

  /// S29.11 secondary button and the red button of the reject sheet.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get s2911_reject;

  /// S29.11 primary button.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt'**
  String get s2911_approve;

  /// S29.11 text button to the admin edit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa trước khi duyệt'**
  String get s2911_editFirst;

  /// S29.11 label of the disabled approve button.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh đang xử lý'**
  String get s2911_processing;

  /// S29.11 toast.
  ///
  /// In vi, this message translates to:
  /// **'Đã duyệt'**
  String get s2911_approved;

  /// S29.11 toast.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối'**
  String get s2911_rejected;

  /// S29.11 own item an admin cannot decide.
  ///
  /// In vi, this message translates to:
  /// **'Cần admin khác duyệt'**
  String get s2911_needsOtherAdmin;

  /// S29.11 toast when the server answers 409 conflict: another admin decided the item first.
  ///
  /// In vi, this message translates to:
  /// **'Admin khác đã xử lý bản này'**
  String get s2911_decidedElsewhere;

  /// S29.11 move on from a blocked item.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp'**
  String get s2911_next;

  /// S29.11-reject sheet title.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối \"{name}\"?'**
  String s2911_rejectTitle(String name);

  /// S29.11-reject sheet body.
  ///
  /// In vi, this message translates to:
  /// **'{name} sẽ thấy lý do và có thể sửa rồi gửi lại.'**
  String s2911_rejectBody(String name);

  /// S29.11-reject quick reason.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh mờ hoặc ngược sáng'**
  String get s2911_reasonBlur;

  /// S29.11-reject quick reason.
  ///
  /// In vi, this message translates to:
  /// **'Sai vị trí'**
  String get s2911_reasonPlace;

  /// S29.11-reject quick reason.
  ///
  /// In vi, this message translates to:
  /// **'Trùng chỗ đã có'**
  String get s2911_reasonDuplicate;

  /// S29.11-reject quick reason.
  ///
  /// In vi, this message translates to:
  /// **'Lộ mặt người lạ'**
  String get s2911_reasonFace;

  /// S29.11-reject quick reason.
  ///
  /// In vi, this message translates to:
  /// **'Thiếu mô tả'**
  String get s2911_reasonText;

  /// S29.11-reject field label.
  ///
  /// In vi, this message translates to:
  /// **'Lý do · 5–300 ký tự'**
  String get s2911_reasonLabel;

  /// S29.11-reject character counter.
  ///
  /// In vi, this message translates to:
  /// **'{n}/300'**
  String s2911_reasonCount(int n);

  /// S29.11-reject cancel.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ'**
  String get s2911_cancel;

  /// S29.11 empty state after the last item.
  ///
  /// In vi, this message translates to:
  /// **'Không còn chỗ đứng chờ duyệt'**
  String get s2911_done;

  /// S29.11 full-screen photo close button.
  ///
  /// In vi, this message translates to:
  /// **'Đóng ảnh'**
  String get s2911_photoClose;

  /// S29.11 placeholder of a photo the server has not finished.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh chưa sẵn sàng'**
  String get s2911_photoPending;

  /// be#200 S29.07-prompt title for a known spot.
  ///
  /// In vi, this message translates to:
  /// **'Bạn vừa đi {length} quanh {spot}'**
  String s2907_promptTitleFill(String length, String spot);

  /// be#200 S29.07-prompt title for a place without a spot.
  ///
  /// In vi, this message translates to:
  /// **'Bạn vừa đi {length} quanh một nơi chưa có trên bản đồ'**
  String s2907_promptTitleNew(String length);

  /// be#200 S29.07-prompt question for a known spot.
  ///
  /// In vi, this message translates to:
  /// **'Góp lối đi này cho bản đồ?'**
  String get s2907_promptBodyFill;

  /// be#200 S29.07-prompt question for a place without a spot.
  ///
  /// In vi, this message translates to:
  /// **'Thêm tên và một ảnh?'**
  String get s2907_promptBodyNew;

  /// be#200 S29.07-prompt button: opens S29.15-fill.
  ///
  /// In vi, this message translates to:
  /// **'Xem lại'**
  String get s2907_promptReview;

  /// be#200 S29.07-prompt main button for a new place: opens S29.15.
  ///
  /// In vi, this message translates to:
  /// **'Xem và góp'**
  String get s2907_promptOpen;

  /// be#200 S29.15 title, new spot.
  ///
  /// In vi, this message translates to:
  /// **'Thêm điểm chụp mới'**
  String get s2915_titleNew;

  /// be#200 S29.15-fill title.
  ///
  /// In vi, this message translates to:
  /// **'Bổ sung bản đồ'**
  String get s2915_titleFill;

  /// be#200 S29.15 close button.
  ///
  /// In vi, this message translates to:
  /// **'Đóng, giữ lại để gửi sau'**
  String get s2915_close;

  /// be#200 S29.15 and S29.07-prompt: delete this walk.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ'**
  String get s2915_drop;

  /// be#200 S29.15 and S29.07-prompt main button.
  ///
  /// In vi, this message translates to:
  /// **'Gửi'**
  String get s2915_send;

  /// be#200 Toast after a walk was queued.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi. Kết quả sẽ báo ở Thông báo.'**
  String get s2915_sent;

  /// be#200 S29.15 empty state: sent, deleted or expired.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi này không còn chờ bạn gửi.'**
  String get s2915_gone;

  /// be#200 S29.15 map for screen readers.
  ///
  /// In vi, this message translates to:
  /// **'Đoạn đường sẽ góp, {length}'**
  String s2915_mapLabel(String length);

  /// be#200 S29.15-fill chip.
  ///
  /// In vi, this message translates to:
  /// **'Sẽ thêm: {parts}'**
  String s2915_adds(String parts);

  /// be#200 S29.15-fill chip.
  ///
  /// In vi, this message translates to:
  /// **'Giữ nguyên: {parts}'**
  String s2915_keeps(String parts);

  /// be#200 Part of s2915_adds.
  ///
  /// In vi, this message translates to:
  /// **'đường đi {length}'**
  String s2915_partPath(String length);

  /// be#200 Part of s2915_keeps.
  ///
  /// In vi, this message translates to:
  /// **'đường đi'**
  String get s2915_partPathKept;

  /// be#200 Part of s2915_adds and s2915_keeps.
  ///
  /// In vi, this message translates to:
  /// **'ranh giới'**
  String get s2915_partBorder;

  /// be#200 Two parts in one chip.
  ///
  /// In vi, this message translates to:
  /// **'{first}, {second}'**
  String s2915_partsAnd(String first, String second);

  /// be#200 S29.15-fill spot card.
  ///
  /// In vi, this message translates to:
  /// **'Tên, ảnh và mô tả giữ nguyên'**
  String get s2915_spotKept;

  /// be#200 S29.15-fill spot card when the spot has no photo.
  ///
  /// In vi, this message translates to:
  /// **'Tên và mô tả giữ nguyên'**
  String get s2915_spotKeptNoPhoto;

  /// be#200 S29.15-fill: somebody completed the spot meanwhile.
  ///
  /// In vi, this message translates to:
  /// **'Nơi này vừa có đủ dữ liệu'**
  String get s2915_complete;

  /// be#200 S29.15 empty photo box.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh'**
  String get s2915_photoAdd;

  /// be#200 S29.15-fill empty photo box.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh bìa (tuỳ chọn)'**
  String get s2915_photoAddOptional;

  /// be#200 S29.15 button on the photo.
  ///
  /// In vi, this message translates to:
  /// **'Đổi ảnh'**
  String get s2915_photoChange;

  /// be#200 S29.15 photo for screen readers.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh bìa'**
  String get s2915_photoLabel;

  /// be#200 S29.15 under the photo.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh này không dùng được. Chọn ảnh khác nhé.'**
  String get s2915_photoBad;

  /// be#200 S29.15 field.
  ///
  /// In vi, this message translates to:
  /// **'Tên điểm'**
  String get s2915_name;

  /// be#200 S29.15 under the name.
  ///
  /// In vi, this message translates to:
  /// **'Từ 3 đến 60 ký tự'**
  String get s2915_nameHint;

  /// be#200 S29.15 field.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực'**
  String get s2915_area;

  /// be#200 S29.15 field while it holds the suggestion.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực · gợi ý theo vị trí'**
  String get s2915_areaSuggested;

  /// be#200 S29.15 area without a suggestion.
  ///
  /// In vi, this message translates to:
  /// **'Chọn khu vực'**
  String get s2915_areaPick;

  /// be#200 S29.15 opens the description.
  ///
  /// In vi, this message translates to:
  /// **'Thêm mô tả (tuỳ chọn)'**
  String get s2915_descriptionAdd;

  /// be#200 S29.15 field.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả'**
  String get s2915_description;

  /// be#200 S29.15 required tick, new spot.
  ///
  /// In vi, this message translates to:
  /// **'Đây là nơi công cộng, ai cũng vào được.'**
  String get s2915_public;

  /// be#200 S29.15-fill and S29.07-prompt, next to the send button.
  ///
  /// In vi, this message translates to:
  /// **'Khi gửi, bạn xác nhận đây là nơi công cộng, ai cũng vào được.'**
  String get s2915_publicBySending;

  /// be#200 S29.15 note, new spot.
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ chỉ hiện ranh giới, lối đi và ảnh bìa, ghi \"Do cộng đồng thêm\". Tên bạn và giờ bạn đi không hiện.'**
  String get s2915_privacyNew;

  /// be#200 S29.15-fill note.
  ///
  /// In vi, this message translates to:
  /// **'Tên bạn và giờ bạn đi không hiện trên bản đồ.'**
  String get s2915_privacyFill;

  /// be#200 S29.15-trim header.
  ///
  /// In vi, this message translates to:
  /// **'Sửa đoạn gửi'**
  String get s2915_trim;

  /// be#200 S29.15-trim: cut off the start.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ {length} đầu'**
  String s2915_trimHead(String length);

  /// be#200 S29.15-trim: cut off the end.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ {length} cuối'**
  String s2915_trimTail(String length);

  /// be#200 S29.15-trim handle for screen readers.
  ///
  /// In vi, this message translates to:
  /// **'Điểm đầu'**
  String get s2915_trimStart;

  /// be#200 S29.15-trim handle for screen readers.
  ///
  /// In vi, this message translates to:
  /// **'Điểm cuối'**
  String get s2915_trimEnd;

  /// be#200 S29.15-trim button.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thêm 10 m đầu'**
  String get s2915_trimHeadMore;

  /// be#200 S29.15-trim button.
  ///
  /// In vi, this message translates to:
  /// **'Lấy lại 10 m đầu'**
  String get s2915_trimHeadLess;

  /// be#200 S29.15-trim button.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thêm 10 m cuối'**
  String get s2915_trimTailMore;

  /// be#200 S29.15-trim button.
  ///
  /// In vi, this message translates to:
  /// **'Lấy lại 10 m cuối'**
  String get s2915_trimTailLess;

  /// be#200 S29.15-trim note.
  ///
  /// In vi, this message translates to:
  /// **'Phần đã cắt không bao giờ được gửi.'**
  String get s2915_trimNote;

  /// be#200 S29.15-trim: nothing useful left.
  ///
  /// In vi, this message translates to:
  /// **'Đoạn còn lại quá ngắn để vẽ bản đồ'**
  String get s2915_tooShort;

  /// be#200 S29.15 and S29.07-prompt reward line.
  ///
  /// In vi, this message translates to:
  /// **'Được đăng thì bạn có một lần giảm giá.'**
  String get s2915_reward;

  /// be#200 Added to s2915_reward while the platform takes no fee.
  ///
  /// In vi, this message translates to:
  /// **'Dùng được khi ứng dụng bắt đầu thu phí.'**
  String get s2915_rewardFeeOff;

  /// be#200 S29.15 and S29.07-prompt: monthly cap reached.
  ///
  /// In vi, this message translates to:
  /// **'Tháng này bạn đã nhận đủ lần giảm giá. Bạn vẫn góp được.'**
  String get s2915_rewardFull;

  /// be#200 S29.15-delete title.
  ///
  /// In vi, this message translates to:
  /// **'Xoá đóng góp này?'**
  String get s2915_deleteTitle;

  /// be#200 S29.15-delete, walk still on the phone.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi {length} sẽ bị xoá khỏi máy. Không lấy lại được.'**
  String s2915_deleteLocal(String length);

  /// be#200 S29.15-delete, walk already sent.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi, ảnh và thông tin đã gửi sẽ bị xoá.'**
  String get s2915_deleteSent;

  /// be#200 S29.15-delete red button.
  ///
  /// In vi, this message translates to:
  /// **'Xoá đóng góp'**
  String get s2915_deleteGo;

  /// be#200 S29.15-delete.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get s2915_deleteKeep;

  /// be#200 S29.15-delete refused by the server.
  ///
  /// In vi, this message translates to:
  /// **'Bản ghi này đã lên bản đồ nên không xoá được.'**
  String get s2915_deletePublished;

  /// be#200 needsFix phone_required.
  ///
  /// In vi, this message translates to:
  /// **'Cần số điện thoại để gửi đường đi.'**
  String get s2915_errPhone;

  /// be#200 needsFix not_eligible.
  ///
  /// In vi, this message translates to:
  /// **'Tính năng đang tạm tắt. Bản ghi vẫn còn trên máy.'**
  String get s2915_errOff;

  /// be#200 needsFix not_found.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chụp này không còn.'**
  String get s2915_errSpotGone;

  /// be#200 needsFix on one field.
  ///
  /// In vi, this message translates to:
  /// **'Phần này chưa hợp lệ. Sửa lại rồi gửi nhé.'**
  String get s2915_errField;

  /// be#200 needsFix, any other reason.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được đường đi này. Kiểm tra lại rồi gửi nhé.'**
  String get s2915_errOther;

  /// be#200 SpotWalkReason too_short.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi quá ngắn để vẽ bản đồ.'**
  String get s2916_reasonTooShort;

  /// be#200 SpotWalkReason poor_gps.
  ///
  /// In vi, this message translates to:
  /// **'GPS không đủ chính xác.'**
  String get s2916_reasonPoorGps;

  /// be#200 SpotWalkReason not_walking.
  ///
  /// In vi, this message translates to:
  /// **'Đoạn này không giống đường đi bộ.'**
  String get s2916_reasonNotWalking;

  /// be#200 SpotWalkReason too_large.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực đã đi quá rộng cho một điểm chụp.'**
  String get s2916_reasonTooLarge;

  /// be#200 SpotWalkReason outside_area.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi nằm ngoài khu của điểm chụp.'**
  String get s2916_reasonOutsideArea;

  /// be#200 SpotWalkReason already_exists.
  ///
  /// In vi, this message translates to:
  /// **'Nơi này đã có trên bản đồ.'**
  String get s2916_reasonAlreadyExists;

  /// be#200 SpotWalkReason content_not_allowed.
  ///
  /// In vi, this message translates to:
  /// **'Tên, mô tả hoặc ảnh không phù hợp.'**
  String get s2916_reasonContent;

  /// be#200 SpotWalkReason not_public_place.
  ///
  /// In vi, this message translates to:
  /// **'Đây không phải nơi công cộng.'**
  String get s2916_reasonNotPublic;

  /// be#200 SpotWalkReason other.
  ///
  /// In vi, this message translates to:
  /// **'Đường đi này không dùng được cho bản đồ.'**
  String get s2916_reasonOther;

  /// S07.02 tag of a studio group chat row, with the member count.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm · {count}'**
  String chatGroupTag(int count);

  /// No description provided for @chatGroupTagPlain.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm'**
  String get chatGroupTagPlain;

  /// S07.01 group app bar: member count.
  ///
  /// In vi, this message translates to:
  /// **'{count} người'**
  String chatGroupPeople(int count);

  /// S07.02 group preview prefixed by the sender's given name.
  ///
  /// In vi, this message translates to:
  /// **'{name}: {text}'**
  String chatGroupPreview(String name, String text);

  /// S07.03 sheet title.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên · {count}'**
  String chatGroupMembersTitle(int count);

  /// No description provided for @chatGroupYou.
  ///
  /// In vi, this message translates to:
  /// **'Bạn'**
  String get chatGroupYou;

  /// No description provided for @chatGroupRoleOwner.
  ///
  /// In vi, this message translates to:
  /// **'Chủ studio'**
  String get chatGroupRoleOwner;

  /// No description provided for @chatGroupRoleStudio.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên studio'**
  String get chatGroupRoleStudio;

  /// No description provided for @chatGroupRoleCustomer.
  ///
  /// In vi, this message translates to:
  /// **'Khách'**
  String get chatGroupRoleCustomer;

  /// No description provided for @chatGroupSideStudio.
  ///
  /// In vi, this message translates to:
  /// **'Studio'**
  String get chatGroupSideStudio;

  /// S07.01 group: sender label over the first bubble of a run.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {tag}'**
  String chatGroupSender(String name, String tag);

  /// No description provided for @chatGroupLeave.
  ///
  /// In vi, this message translates to:
  /// **'Rời nhóm'**
  String get chatGroupLeave;

  /// No description provided for @chatGroupLeaveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Rời nhóm?'**
  String get chatGroupLeaveTitle;

  /// No description provided for @chatGroupLeaveBody.
  ///
  /// In vi, this message translates to:
  /// **'Bạn sẽ không đọc hay gửi tin trong nhóm này nữa. Studio có thể thêm bạn lại, khi đó bạn chỉ thấy tin từ lúc vào lại.'**
  String get chatGroupLeaveBody;

  /// No description provided for @chatGroupStay.
  ///
  /// In vi, this message translates to:
  /// **'Ở lại'**
  String get chatGroupStay;

  /// No description provided for @chatGroupClosed.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm đã đóng, chỉ để đọc.'**
  String get chatGroupClosed;

  /// No description provided for @chatGroupContactLocked.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại, email và link chưa gửi được trong nhóm. Liên hệ mở sau khi bạn thanh toán.'**
  String get chatGroupContactLocked;

  /// No description provided for @chatErrContactLocked.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được tin này: liên hệ chỉ mở sau khi thanh toán.'**
  String get chatErrContactLocked;

  /// No description provided for @chatGroupRemoved.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không còn trong nhóm này'**
  String get chatGroupRemoved;

  /// No description provided for @chatGroupSysCreated.
  ///
  /// In vi, this message translates to:
  /// **'{actor} đã tạo nhóm «{title}»'**
  String chatGroupSysCreated(String actor, String title);

  /// No description provided for @chatGroupSysJoined.
  ///
  /// In vi, this message translates to:
  /// **'{name} đã vào nhóm'**
  String chatGroupSysJoined(String name);

  /// No description provided for @chatGroupSysJoinedYou.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã vào nhóm'**
  String get chatGroupSysJoinedYou;

  /// No description provided for @chatGroupSysLeft.
  ///
  /// In vi, this message translates to:
  /// **'{name} đã rời nhóm'**
  String chatGroupSysLeft(String name);

  /// No description provided for @chatGroupSysRemoved.
  ///
  /// In vi, this message translates to:
  /// **'{name} đã bị xoá khỏi nhóm'**
  String chatGroupSysRemoved(String name);

  /// No description provided for @chatGroupSysRemovedYou.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã bị xoá khỏi nhóm'**
  String get chatGroupSysRemovedYou;

  /// No description provided for @chatGroupSysRenamed.
  ///
  /// In vi, this message translates to:
  /// **'{actor} đã đổi tên nhóm thành «{title}»'**
  String chatGroupSysRenamed(String actor, String title);

  /// No description provided for @chatGroupMemberFallback.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên'**
  String get chatGroupMemberFallback;

  /// No description provided for @chatGroupSysClosed.
  ///
  /// In vi, this message translates to:
  /// **'Nhóm đã đóng'**
  String get chatGroupSysClosed;

  /// No description provided for @chatGroupMembersError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được danh sách thành viên'**
  String get chatGroupMembersError;

  /// No description provided for @configErrorTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được dữ liệu ứng dụng'**
  String get configErrorTitle;

  /// No description provided for @configErrorBody.
  ///
  /// In vi, this message translates to:
  /// **'Lần mở đầu tiên cần kết nối mạng để tải danh sách ngân hàng, khu vực và danh mục. Kiểm tra mạng rồi thử lại.'**
  String get configErrorBody;

  /// No description provided for @configErrorRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get configErrorRetry;

  /// No description provided for @normalisationTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chuẩn hoá dữ liệu'**
  String get normalisationTitle;

  /// No description provided for @normalisationBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get normalisationBack;

  /// No description provided for @normalisationGateActive.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã dùng hết đơn miễn phí. Hoàn tất các mục dưới đây để tiếp tục nhận đơn.'**
  String get normalisationGateActive;

  /// No description provided for @normalisationAllDone.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu của bạn đã chuẩn hoá. Bạn không bị giới hạn đơn.'**
  String get normalisationAllDone;

  /// No description provided for @normalisationIntro.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất các mục dưới đây trước khi hết đơn miễn phí để không bị gián đoạn.'**
  String get normalisationIntro;

  /// No description provided for @normalisationItemsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cần hoàn tất'**
  String get normalisationItemsTitle;

  /// No description provided for @normalisationItemPhone.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh số điện thoại'**
  String get normalisationItemPhone;

  /// No description provided for @normalisationItemPayout.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản nhận tiền'**
  String get normalisationItemPayout;

  /// No description provided for @normalisationItemOther.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin bổ sung'**
  String get normalisationItemOther;

  /// No description provided for @normalisationMet.
  ///
  /// In vi, this message translates to:
  /// **'Đã hoàn tất'**
  String get normalisationMet;

  /// No description provided for @normalisationUnmet.
  ///
  /// In vi, this message translates to:
  /// **'Chưa hoàn tất'**
  String get normalisationUnmet;

  /// No description provided for @normalisationViaStaff.
  ///
  /// In vi, this message translates to:
  /// **'Đã chuẩn hoá bởi nhân viên'**
  String get normalisationViaStaff;

  /// No description provided for @normalisationActionPhone.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh số điện thoại'**
  String get normalisationActionPhone;

  /// No description provided for @normalisationActionPayout.
  ///
  /// In vi, this message translates to:
  /// **'Thêm tài khoản nhận tiền'**
  String get normalisationActionPayout;

  /// No description provided for @normalisationProposalsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Nhân viên đã nhập giúp bạn'**
  String get normalisationProposalsTitle;

  /// No description provided for @normalisationProposalPayout.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản nhận tiền do nhân viên nhập'**
  String get normalisationProposalPayout;

  /// No description provided for @normalisationProposalOther.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin do nhân viên nhập'**
  String get normalisationProposalOther;

  /// No description provided for @normalisationProposalReview.
  ///
  /// In vi, this message translates to:
  /// **'Xem và xác nhận'**
  String get normalisationProposalReview;

  /// No description provided for @normalisationLoadError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được danh sách. Thử lại.'**
  String get normalisationLoadError;

  /// No description provided for @normalisationConfirmTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận thông tin nhân viên đã nhập'**
  String get normalisationConfirmTitle;

  /// No description provided for @normalisationConfirmNote.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ xác nhận nếu đây đúng là tài khoản của bạn. Số tài khoản được che, chỉ hiện 4 số cuối.'**
  String get normalisationConfirmNote;

  /// No description provided for @normalisationBank.
  ///
  /// In vi, this message translates to:
  /// **'Ngân hàng'**
  String get normalisationBank;

  /// No description provided for @normalisationAccountNumber.
  ///
  /// In vi, this message translates to:
  /// **'Số tài khoản'**
  String get normalisationAccountNumber;

  /// No description provided for @normalisationHolder.
  ///
  /// In vi, this message translates to:
  /// **'Chủ tài khoản'**
  String get normalisationHolder;

  /// No description provided for @normalisationPayoutDelay.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản mới có hiệu lực sau 72 giờ, như mọi lần đổi tài khoản nhận tiền.'**
  String get normalisationPayoutDelay;

  /// No description provided for @normalisationConfirmAction.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get normalisationConfirmAction;

  /// No description provided for @normalisationRejectAction.
  ///
  /// In vi, this message translates to:
  /// **'Không đúng, từ chối'**
  String get normalisationRejectAction;

  /// No description provided for @normalisationClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get normalisationClose;

  /// No description provided for @normalisationConfirmed.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác nhận.'**
  String get normalisationConfirmed;

  /// No description provided for @normalisationRejected.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối. Tài khoản của bạn không thay đổi.'**
  String get normalisationRejected;

  /// No description provided for @normalisationErrorExpired.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất này đã hết hạn hoặc đã được trả lời.'**
  String get normalisationErrorExpired;

  /// No description provided for @normalisationErrorNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy đề xuất này.'**
  String get normalisationErrorNotFound;

  /// No description provided for @normalisationErrorConflict.
  ///
  /// In vi, this message translates to:
  /// **'Đang có khoản chi chưa xong, thử lại sau.'**
  String get normalisationErrorConflict;

  /// No description provided for @normalisationErrorGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được. Thử lại.'**
  String get normalisationErrorGeneric;

  /// No description provided for @normalisationRequired.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã dùng hết đơn miễn phí. Chuẩn hoá dữ liệu để tiếp tục.'**
  String get normalisationRequired;

  /// No description provided for @normalisationRequiredAction.
  ///
  /// In vi, this message translates to:
  /// **'Chuẩn hoá'**
  String get normalisationRequiredAction;

  /// No description provided for @uploadContactInfoTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh có thông tin liên hệ'**
  String get uploadContactInfoTitle;

  /// No description provided for @uploadContactInfoBody.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại, Zalo, link, mã QR không được đăng. Liên hệ chỉ mở sau khi thanh toán.'**
  String get uploadContactInfoBody;

  /// No description provided for @uploadContactInfoSnack.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh có thông tin liên hệ (số điện thoại, Zalo, link, mã QR). Liên hệ chỉ mở sau khi thanh toán.'**
  String get uploadContactInfoSnack;

  /// No description provided for @uploadRulesLink.
  ///
  /// In vi, this message translates to:
  /// **'Xem quy định'**
  String get uploadRulesLink;

  /// No description provided for @uploadSuspendedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bạn tạm không tải được ảnh tới {until}'**
  String uploadSuspendedTitle(String until);

  /// No description provided for @uploadSuspendedReason.
  ///
  /// In vi, this message translates to:
  /// **'Do vi phạm quy định thông tin liên hệ.'**
  String get uploadSuspendedReason;

  /// No description provided for @uploadSuspendedDetails.
  ///
  /// In vi, this message translates to:
  /// **'Xem chi tiết'**
  String get uploadSuspendedDetails;

  /// No description provided for @uploadUntilToday.
  ///
  /// In vi, this message translates to:
  /// **'{time} hôm nay'**
  String uploadUntilToday(String time);

  /// No description provided for @uploadBlockedTile.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ ảnh bị chặn'**
  String get uploadBlockedTile;

  /// No description provided for @settingsViolations.
  ///
  /// In vi, this message translates to:
  /// **'Vi phạm của tôi'**
  String get settingsViolations;

  /// No description provided for @settingsViolationsUploadLocked.
  ///
  /// In vi, this message translates to:
  /// **'Khoá tải ảnh tới {until}'**
  String settingsViolationsUploadLocked(String until);

  /// No description provided for @settingsViolationsOrdersPaused.
  ///
  /// In vi, this message translates to:
  /// **'Tạm dừng nhận đơn tới {until}'**
  String settingsViolationsOrdersPaused(String until);

  /// No description provided for @settingsViolationsBody.
  ///
  /// In vi, this message translates to:
  /// **'Lý do và khiếu nại'**
  String get settingsViolationsBody;

  /// No description provided for @violationsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Vi phạm của tôi'**
  String get violationsTitle;

  /// No description provided for @violationsUploadLocked.
  ///
  /// In vi, this message translates to:
  /// **'Bạn tạm không tải được ảnh tới {until}'**
  String violationsUploadLocked(String until);

  /// No description provided for @violationsUploadLockedBody.
  ///
  /// In vi, this message translates to:
  /// **'Chat và booking vẫn dùng bình thường.'**
  String get violationsUploadLockedBody;

  /// No description provided for @violationsOrdersPaused.
  ///
  /// In vi, this message translates to:
  /// **'Bạn tạm không nhận đơn mới tới {date}'**
  String violationsOrdersPaused(String date);

  /// No description provided for @violationsOrdersPausedBody.
  ///
  /// In vi, this message translates to:
  /// **'Booking đã nhận vẫn chạy.'**
  String get violationsOrdersPausedBody;

  /// No description provided for @violationsRuleIntro.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh có số điện thoại, Zalo, link hoặc mã QR bị chặn khi liên hệ chưa mở. Vi phạm tính trong 90 ngày;'**
  String get violationsRuleIntro;

  /// No description provided for @violationsNextWarning.
  ///
  /// In vi, this message translates to:
  /// **'lần tới sẽ là cảnh cáo chính thức.'**
  String get violationsNextWarning;

  /// No description provided for @violationsNextUploadLock.
  ///
  /// In vi, this message translates to:
  /// **'lần tới sẽ khoá tải ảnh 24 giờ.'**
  String get violationsNextUploadLock;

  /// No description provided for @violationsNextOrdersPause.
  ///
  /// In vi, this message translates to:
  /// **'lần tới sẽ tạm dừng nhận đơn 7 ngày.'**
  String get violationsNextOrdersPause;

  /// No description provided for @violationsNextStaffReview.
  ///
  /// In vi, this message translates to:
  /// **'lần tới nhân viên sẽ xem xét tài khoản.'**
  String get violationsNextStaffReview;

  /// No description provided for @violationsNextOrdersPausedLast.
  ///
  /// In vi, this message translates to:
  /// **'nhân viên sẽ xem xét tài khoản nếu còn vi phạm.'**
  String get violationsNextOrdersPausedLast;

  /// No description provided for @violationsRulesLink.
  ///
  /// In vi, this message translates to:
  /// **'Xem quy định'**
  String get violationsRulesLink;

  /// No description provided for @violationsRowImage.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh · {kind}'**
  String violationsRowImage(String kind);

  /// No description provided for @violationsRowText.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung · {kind}'**
  String violationsRowText(String kind);

  /// No description provided for @violationsKindPhone.
  ///
  /// In vi, this message translates to:
  /// **'số điện thoại'**
  String get violationsKindPhone;

  /// No description provided for @violationsKindEmail.
  ///
  /// In vi, this message translates to:
  /// **'email'**
  String get violationsKindEmail;

  /// No description provided for @violationsKindLink.
  ///
  /// In vi, this message translates to:
  /// **'link'**
  String get violationsKindLink;

  /// No description provided for @violationsKindZalo.
  ///
  /// In vi, this message translates to:
  /// **'Zalo'**
  String get violationsKindZalo;

  /// No description provided for @violationsKindSocial.
  ///
  /// In vi, this message translates to:
  /// **'mạng xã hội'**
  String get violationsKindSocial;

  /// No description provided for @violationsKindQr.
  ///
  /// In vi, this message translates to:
  /// **'mã QR'**
  String get violationsKindQr;

  /// No description provided for @violationsMeta.
  ///
  /// In vi, this message translates to:
  /// **'{date} · \"{evidence}\"'**
  String violationsMeta(String date, String evidence);

  /// No description provided for @violationsAppealUntil.
  ///
  /// In vi, this message translates to:
  /// **'khiếu nại tới {date}'**
  String violationsAppealUntil(String date);

  /// No description provided for @violationsAppealExpired.
  ///
  /// In vi, this message translates to:
  /// **'hết hạn khiếu nại'**
  String get violationsAppealExpired;

  /// No description provided for @violationsVoidedNote.
  ///
  /// In vi, this message translates to:
  /// **'đọc nhầm, không tính'**
  String get violationsVoidedNote;

  /// No description provided for @violationsLevel1.
  ///
  /// In vi, this message translates to:
  /// **'Nhắc nhở'**
  String get violationsLevel1;

  /// No description provided for @violationsLevel2.
  ///
  /// In vi, this message translates to:
  /// **'Cảnh cáo'**
  String get violationsLevel2;

  /// No description provided for @violationsLevel3.
  ///
  /// In vi, this message translates to:
  /// **'Khoá tải ảnh'**
  String get violationsLevel3;

  /// No description provided for @violationsLevel4.
  ///
  /// In vi, this message translates to:
  /// **'Tạm dừng nhận đơn'**
  String get violationsLevel4;

  /// No description provided for @violationsLevel5.
  ///
  /// In vi, this message translates to:
  /// **'Nhân viên xem xét'**
  String get violationsLevel5;

  /// No description provided for @violationsVoided.
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ'**
  String get violationsVoided;

  /// No description provided for @violationsAppealPending.
  ///
  /// In vi, this message translates to:
  /// **'Đang xem khiếu nại'**
  String get violationsAppealPending;

  /// No description provided for @violationsAppealUpheld.
  ///
  /// In vi, this message translates to:
  /// **'Giữ nguyên'**
  String get violationsAppealUpheld;

  /// No description provided for @violationsAppealAction.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh không có thông tin liên hệ?'**
  String get violationsAppealAction;

  /// No description provided for @violationsAppealTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại vi phạm {date}'**
  String violationsAppealTitle(String date);

  /// No description provided for @violationsAppealIntro.
  ///
  /// In vi, this message translates to:
  /// **'Đội hỗ trợ xem lại ảnh gốc trong 24 giờ. Nếu máy đọc nhầm, vi phạm được huỷ, hình phạt tính lại và bạn gửi lại được đúng ảnh này.'**
  String get violationsAppealIntro;

  /// No description provided for @violationsAppealNoteLabel.
  ///
  /// In vi, this message translates to:
  /// **'Vì sao ảnh không có thông tin liên hệ? (tuỳ chọn)'**
  String get violationsAppealNoteLabel;

  /// No description provided for @violationsAppealCount.
  ///
  /// In vi, this message translates to:
  /// **'{n} / 300'**
  String violationsAppealCount(int n);

  /// No description provided for @violationsAppealOnce.
  ///
  /// In vi, this message translates to:
  /// **'Mỗi vi phạm chỉ khiếu nại một lần.'**
  String get violationsAppealOnce;

  /// No description provided for @violationsAppealSend.
  ///
  /// In vi, this message translates to:
  /// **'Gửi khiếu nại'**
  String get violationsAppealSend;

  /// No description provided for @violationsAppealSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi khiếu nại. Bạn sẽ nhận kết quả trong 24 giờ.'**
  String get violationsAppealSent;

  /// No description provided for @violationsAppealAlready.
  ///
  /// In vi, this message translates to:
  /// **'Vi phạm này đã được khiếu nại.'**
  String get violationsAppealAlready;

  /// No description provided for @violationsAppealLate.
  ///
  /// In vi, this message translates to:
  /// **'Đã quá hạn khiếu nại 14 ngày.'**
  String get violationsAppealLate;

  /// No description provided for @violationsAppealFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được khiếu nại. Thử lại.'**
  String get violationsAppealFailed;

  /// No description provided for @violationsLoadFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được danh sách vi phạm.'**
  String get violationsLoadFailed;

  /// No description provided for @violationsRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get violationsRetry;

  /// No description provided for @violationsEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa có vi phạm nào'**
  String get violationsEmptyTitle;

  /// No description provided for @violationsEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Khi có, lý do và cách khiếu nại hiện ở đây.'**
  String get violationsEmptyBody;

  /// No description provided for @chatContactLocked.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại, email và link chưa gửi được. Liên hệ mở sau khi thanh toán.'**
  String get chatContactLocked;

  /// No description provided for @eventChatErrContactLeak.
  ///
  /// In vi, this message translates to:
  /// **'Không gửi số điện thoại, email hay link trong nhóm sự kiện.'**
  String get eventChatErrContactLeak;

  /// No description provided for @fieldErrContactLeak.
  ///
  /// In vi, this message translates to:
  /// **'Không ghi số điện thoại, email hay link ở đây.'**
  String get fieldErrContactLeak;

  /// #431 label on an internal sponsor card (studio, photographer or vendor)
  ///
  /// In vi, this message translates to:
  /// **'Được tài trợ'**
  String get adSponsored;

  /// #431 label on an AdMob banner
  ///
  /// In vi, this message translates to:
  /// **'Quảng cáo'**
  String get adLabel;

  /// #431 tile after the free photographers on S02.06/S02.07
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm {count} thợ'**
  String adUnlockTitle(int count);

  /// #431 hint under adUnlockTitle
  ///
  /// In vi, this message translates to:
  /// **'Xem một quảng cáo ngắn để mở khóa'**
  String get adUnlockHint;

  /// #431 outline button on the unlock tile
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa'**
  String get adUnlockAction;

  /// #431 static button of the sponsor sheet; unlocks the next photographers
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get adContinue;

  /// #436 S09.04 sheet title.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập Web / Desktop'**
  String get webLoginTitle;

  /// #436 S30.07 title in /scan?mode=web-login.
  ///
  /// In vi, this message translates to:
  /// **'Quét QR đăng nhập Web'**
  String get webLoginScanTitle;

  /// #436 S30.07 hint in /scan?mode=web-login.
  ///
  /// In vi, this message translates to:
  /// **'Mở dashboard trên máy tính và quét mã QR ở trang đăng nhập.'**
  String get webLoginScanHint;

  /// #436 S09.04 device card when the server has no browser label.
  ///
  /// In vi, this message translates to:
  /// **'Trình duyệt không rõ'**
  String get webLoginDeviceUnknown;

  /// #436 S09.04 masked IP of the desktop.
  ///
  /// In vi, this message translates to:
  /// **'IP {ip}'**
  String webLoginIp(String ip);

  /// #436 S09.04 time the desktop created the QR (VN time HH:mm).
  ///
  /// In vi, this message translates to:
  /// **'Lúc {time}'**
  String webLoginAt(String time);

  /// #436 S09.04 anti-phishing warning.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ xác nhận nếu chính bạn đang mở trang dashboard trên máy tính. Không quét mã do người khác gửi.'**
  String get webLoginWarning;

  /// #436 S09.04 label above the three numbers.
  ///
  /// In vi, this message translates to:
  /// **'Chọn số đang hiện trên máy tính'**
  String get webLoginPickNumber;

  /// #436 S09.04 primary button.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận đăng nhập'**
  String get webLoginConfirm;

  /// #436 S09.04 text button that rejects the sign-in.
  ///
  /// In vi, this message translates to:
  /// **'Không phải tôi'**
  String get webLoginNotMe;

  /// #436 S09.04 SnackBar after approval.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác nhận. Máy tính sẽ tự vào dashboard.'**
  String get webLoginDone;

  /// #436 S09.04 SnackBar after "Không phải tôi".
  ///
  /// In vi, this message translates to:
  /// **'Đã huỷ yêu cầu đăng nhập.'**
  String get webLoginRejected;

  /// #436 S09.04 error qr_login_not_allowed.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản này không đăng nhập được dashboard. Chỉ staff và chủ studio dùng được.'**
  String get webLoginErrNotAllowed;

  /// #436 S09.04 error qr_login_expired (or not_found).
  ///
  /// In vi, this message translates to:
  /// **'Mã QR đã hết hạn. Tải lại mã trên máy tính rồi quét lại.'**
  String get webLoginErrExpired;

  /// #436 S09.04 error qr_login_used.
  ///
  /// In vi, this message translates to:
  /// **'Mã này đã được dùng.'**
  String get webLoginErrUsed;

  /// #436 S09.04 error qr_login_mismatch; the session is rejected.
  ///
  /// In vi, this message translates to:
  /// **'Số không khớp nên yêu cầu đã bị huỷ. Tải lại mã trên máy tính.'**
  String get webLoginErrMismatch;

  /// #436 S09.04 error unauthenticated (e.g. staff sessions revoked).
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập lại app rồi quét lại mã.'**
  String get webLoginErrSignInAgain;

  /// #436 S09.04 offline error.
  ///
  /// In vi, this message translates to:
  /// **'Không có kết nối. Kiểm tra mạng rồi thử lại.'**
  String get webLoginErrOffline;

  /// #436 S09.04 any other error.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xác nhận được. Thử lại sau.'**
  String get webLoginErrFailed;

  /// #436 S09.04 close button in an error state.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get webLoginClose;

  /// #436 S30.07 web-login mode: a code that is not a login QR.
  ///
  /// In vi, this message translates to:
  /// **'Đây không phải mã đăng nhập Web.'**
  String get webLoginNotLoginCode;

  /// #436 S09.02 row for staff and studio owners.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập Web / Desktop'**
  String get settingsWebLogin;

  /// #436 S09.02 row subtitle.
  ///
  /// In vi, this message translates to:
  /// **'Quét mã QR trên máy tính để vào dashboard'**
  String get settingsWebLoginBody;

  /// be#202: how a screen reader reads an amount taken off (shown as −150.000₫).
  ///
  /// In vi, this message translates to:
  /// **'trừ {amount}'**
  String moneyOff(String amount);

  /// be#202 S04.03-reward, S05.02 (customer), S22.01: the contribution discount row.
  ///
  /// In vi, this message translates to:
  /// **'Giảm giá đóng góp điểm chụp'**
  String get discountLine;

  /// be#202 S04.04 line under the amount.
  ///
  /// In vi, this message translates to:
  /// **'Đã giảm {amount} nhờ đóng góp điểm chụp'**
  String payDiscountNote(String amount);

  /// be#202 S05.02, S22.01: the price before the discount.
  ///
  /// In vi, this message translates to:
  /// **'Giá'**
  String get payDetailPrice;

  /// be#202 sheet when the total to pay is not the one shown.
  ///
  /// In vi, this message translates to:
  /// **'Tổng tiền vừa thay đổi'**
  String get totalChangedTitle;

  /// be#202 total-changed sheet body.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra lại trước khi thanh toán.'**
  String get totalChangedBody;

  /// be#202 total-changed sheet row.
  ///
  /// In vi, this message translates to:
  /// **'Tổng trước đó'**
  String get totalChangedBefore;

  /// be#202 total-changed sheet row.
  ///
  /// In vi, this message translates to:
  /// **'Tổng mới'**
  String get totalChangedAfter;

  /// be#202 total-changed sheet: go on with the new total.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý'**
  String get totalChangedAccept;

  /// be#202 total-changed sheet: do not pay the new total.
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get totalChangedKeep;

  /// S23.09 (#444) title of the in-app back office.
  ///
  /// In vi, this message translates to:
  /// **'Việc nội bộ'**
  String get s2309_title;

  /// S23.09-locked heading.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận đó là bạn'**
  String get s2309_lockTitle;

  /// S23.09-locked explanation.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu khách hàng chỉ mở sau khi xác thực hai lớp. Việc này cần làm lại sau 12 giờ.'**
  String get s2309_lockBody;

  /// S23.09-locked main button: sign in again, then the TOTP code.
  ///
  /// In vi, this message translates to:
  /// **'Xác thực để mở'**
  String get s2309_lockGo;

  /// S23.09-locked note in place of the button when no second factor is set up.
  ///
  /// In vi, this message translates to:
  /// **'Cài xác thực hai lớp trên dashboard trước'**
  String get s2309_lockEnrol;

  /// S23 placeholder until the screen of the queue is built.
  ///
  /// In vi, this message translates to:
  /// **'Mục này chưa mở trên điện thoại'**
  String get s2309_soonTitle;

  /// S23 placeholder, second line.
  ///
  /// In vi, this message translates to:
  /// **'Bạn làm việc này trên dashboard nhé.'**
  String get s2309_soonBody;

  /// S23 banner when the server cannot be reached; nothing is saved on the phone.
  ///
  /// In vi, this message translates to:
  /// **'Mất mạng. Có mạng lại mới xử lý được.'**
  String get s23_offline;

  /// S23 title of the card for work that is not in the app; text, not a button.
  ///
  /// In vi, this message translates to:
  /// **'Làm trên dashboard'**
  String get s23_dashboardOnly;

  /// S23 default label of the reason field.
  ///
  /// In vi, this message translates to:
  /// **'Lý do (chỉ nhân viên thấy)'**
  String get s23_reasonLabel;

  /// S23 under the reason field.
  ///
  /// In vi, this message translates to:
  /// **'Từ {min} đến {max} ký tự'**
  String s23_reasonHelp(int min, int max);

  /// S23 counter of the reason field.
  ///
  /// In vi, this message translates to:
  /// **'{count}/{max}'**
  String s23_reasonCount(int count, int max);

  /// S23 how long an item has waited, under an hour.
  ///
  /// In vi, this message translates to:
  /// **'{count} phút'**
  String s23_waitMinutes(int count);

  /// S23 how long an item has waited, under two days.
  ///
  /// In vi, this message translates to:
  /// **'{count} giờ'**
  String s23_waitHours(int count);

  /// S23 how long an item has waited, from two days on.
  ///
  /// In vi, this message translates to:
  /// **'{count} ngày'**
  String s23_waitDays(int count);

  /// S23 red label of an overdue item, always in hours.
  ///
  /// In vi, this message translates to:
  /// **'Chờ {count} giờ'**
  String s23_overdue(int count);

  /// S23 screen reader text of the overdue label.
  ///
  /// In vi, this message translates to:
  /// **'Quá hạn, đã chờ {count} giờ'**
  String s23_overdueA11y(int count);

  /// S23.09 heading above the queues.
  ///
  /// In vi, this message translates to:
  /// **'Cần làm'**
  String get s2309_section;

  /// S23.09 when the numbers were read, HH:mm Vietnamese time.
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật lúc {time}'**
  String s2309_updated(String time);

  /// S23.09 when every queue is empty.
  ///
  /// In vi, this message translates to:
  /// **'Không còn việc nào đang chờ'**
  String get s2309_empty;

  /// S23.09 last line.
  ///
  /// In vi, this message translates to:
  /// **'Chi trả, thuế và cấu hình làm trên dashboard.'**
  String get s2309_foot;

  /// S23.09 under the name; left is s23_waitHours or s23_waitMinutes.
  ///
  /// In vi, this message translates to:
  /// **'{role} · đăng nhập còn {left}'**
  String s2309_session(String role, String left);

  /// S23.09 row; wait is s23_waitMinutes, s23_waitHours or s23_waitDays.
  ///
  /// In vi, this message translates to:
  /// **'Lâu nhất chờ {wait}'**
  String s2309_oldest(String wait);

  /// S23.09 row badge: how many items are overdue.
  ///
  /// In vi, this message translates to:
  /// **'{count} quá hạn'**
  String s2309_late(int count);

  /// S23.09 row, screen reader text of the number.
  ///
  /// In vi, this message translates to:
  /// **'{count} việc đang chờ'**
  String s2309_openA11y(int count);

  /// S23.09 row of an empty queue.
  ///
  /// In vi, this message translates to:
  /// **'Không có việc chờ'**
  String get s2309_none;

  /// S23.09 row of a queue the server could not count; no number is shown.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được'**
  String get s2309_failed;

  /// S23.09 staff role admin.
  ///
  /// In vi, this message translates to:
  /// **'Quản trị'**
  String get s2309_roleAdmin;

  /// S23.09 staff role finance.
  ///
  /// In vi, this message translates to:
  /// **'Tài chính'**
  String get s2309_roleFinance;

  /// S23.09 staff role support.
  ///
  /// In vi, this message translates to:
  /// **'Hỗ trợ'**
  String get s2309_roleSupport;

  /// S23.09 staff role sales.
  ///
  /// In vi, this message translates to:
  /// **'Kinh doanh'**
  String get s2309_roleSales;

  /// S23.06 name of the queue.
  ///
  /// In vi, this message translates to:
  /// **'Hộp thư'**
  String get s23_queueInbox;

  /// S23.05 name of the queue.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo'**
  String get s23_queueReports;

  /// S23.01 name of the queue.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại'**
  String get s23_queueDisputes;

  /// S23.07 name of the queue.
  ///
  /// In vi, this message translates to:
  /// **'Giải thưởng'**
  String get s23_queueAwards;

  /// S23.02 name of the queue.
  ///
  /// In vi, this message translates to:
  /// **'Chi trả'**
  String get s23_queuePayouts;

  /// S23.03 name of the queue.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tiền'**
  String get s23_queueRefunds;

  /// S23.04 name of the queue.
  ///
  /// In vi, this message translates to:
  /// **'Xác minh'**
  String get s23_queueVerifications;

  /// S23 when the server refuses an action of a staff member who still has a role.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không có quyền làm việc này.'**
  String get s23_forbidden;

  /// S23 when a colleague was first, or the item is gone.
  ///
  /// In vi, this message translates to:
  /// **'Vừa được xử lý'**
  String get s23_handled;

  /// S23 when there were too many requests; what was typed stays.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại sau ít phút'**
  String get s23_busy;

  /// S23.06 first tab, before its number is known.
  ///
  /// In vi, this message translates to:
  /// **'Chờ trả lời'**
  String get s2306_tabAwaiting;

  /// S23.06 first tab with the number of threads waiting for staff.
  ///
  /// In vi, this message translates to:
  /// **'Chờ trả lời · {count}'**
  String s2306_tabAwaitingCount(int count);

  /// S23.06 second tab: open threads this staff member handles.
  ///
  /// In vi, this message translates to:
  /// **'Của tôi'**
  String get s2306_tabMine;

  /// S23.06 third tab.
  ///
  /// In vi, this message translates to:
  /// **'Đã đóng'**
  String get s2306_tabClosed;

  /// S23.06 empty first tab.
  ///
  /// In vi, this message translates to:
  /// **'Không còn ai chờ'**
  String get s2306_emptyAwaiting;

  /// S23.06 empty second tab.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa nhận hội thoại nào'**
  String get s2306_emptyMine;

  /// S23.06 empty third tab.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có hội thoại nào đã đóng'**
  String get s2306_emptyClosed;

  /// S23.06 button at the end of the list after the next page failed.
  ///
  /// In vi, this message translates to:
  /// **'Tải tiếp'**
  String get s2306_loadMore;

  /// S23.06 kind of a thread: the customer asks for help.
  ///
  /// In vi, this message translates to:
  /// **'Trợ giúp'**
  String get s2306_help;

  /// S23.06 kind of a thread: it belongs to a dispute.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại'**
  String get s2306_dispute;

  /// S23.06 title of a dispute thread.
  ///
  /// In vi, this message translates to:
  /// **'Khiếu nại #{code}'**
  String s2306_disputeName(String code);

  /// S23.06 when the account has no name.
  ///
  /// In vi, this message translates to:
  /// **'Người dùng'**
  String get s2306_noName;

  /// S23.06 role of a sender, after the kind or the name.
  ///
  /// In vi, this message translates to:
  /// **'khách'**
  String get s2306_customer;

  /// S23.06 role of a sender, after the kind or the name.
  ///
  /// In vi, this message translates to:
  /// **'thợ'**
  String get s2306_provider;

  /// S23.06 mark of a thread this staff member handles.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đang xử lý'**
  String get s2306_mine;

  /// S23.06 mark of a thread a colleague handles.
  ///
  /// In vi, this message translates to:
  /// **'Đã có người nhận'**
  String get s2306_taken;

  /// S23.06-chat main button while nobody handles the thread.
  ///
  /// In vi, this message translates to:
  /// **'Nhận xử lý'**
  String get s2306_claim;

  /// S23.06-chat in place of the name of a colleague that is not known.
  ///
  /// In vi, this message translates to:
  /// **'Đồng nghiệp khác'**
  String get s2306_colleague;

  /// S23.06-chat in place of the reply box.
  ///
  /// In vi, this message translates to:
  /// **'{name} đang xử lý hội thoại này. Bạn chỉ xem được.'**
  String s2306_heldBy(String name);

  /// S23.06-chat in place of the reply box, when a colleague was first.
  ///
  /// In vi, this message translates to:
  /// **'{name} vừa nhận hội thoại này'**
  String s2306_takenBy(String name);

  /// S23.06-chat in place of the reply box of a closed dispute thread.
  ///
  /// In vi, this message translates to:
  /// **'Hội thoại đã đóng'**
  String get s2306_ended;

  /// S23.06-chat above the reply box of a closed help thread.
  ///
  /// In vi, this message translates to:
  /// **'Hội thoại đã đóng. Trả lời sẽ mở lại.'**
  String get s2306_reopens;

  /// S23.06-chat reply box; the customer never sees the staff member's name.
  ///
  /// In vi, this message translates to:
  /// **'Trả lời với tên Hỗ trợ…'**
  String get s2306_replyHint;

  /// S23.06-chat screen reader text of the send button.
  ///
  /// In vi, this message translates to:
  /// **'Gửi'**
  String get s2306_send;

  /// S23.06-chat under a staff message.
  ///
  /// In vi, this message translates to:
  /// **'Gửi với tên Hỗ trợ · {time}'**
  String s2306_sentAs(String time);

  /// S23.06-chat under a reply on its way.
  ///
  /// In vi, this message translates to:
  /// **'Đang gửi…'**
  String get s2306_sending;

  /// S23.06-chat under a failed reply.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được'**
  String get s2306_notSent;

  /// S23.06-chat button under a failed reply.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại'**
  String get s2306_resend;

  /// S23.06-chat above the first message when older ones exist.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ hiện {count} tin gần nhất'**
  String s2306_newestOnly(int count);

  /// S23.06-chat thread without messages.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tin nhắn'**
  String get s2306_noMessages;

  /// S23.06-chat menu entry and title of the notes sheet.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú nội bộ'**
  String get s2306_notes;

  /// S23.06-chat menu entry when there are notes.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú nội bộ · {count}'**
  String s2306_notesCount(int count);

  /// S23.06-chat mark of the notes sheet.
  ///
  /// In vi, this message translates to:
  /// **'Khách không thấy'**
  String get s2306_notesHidden;

  /// S23.06-chat notes sheet without notes.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ghi chú'**
  String get s2306_notesEmpty;

  /// S23.06-chat label of the note field.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú cho đồng nghiệp'**
  String get s2306_noteLabel;

  /// S23.06-chat button of the notes sheet.
  ///
  /// In vi, this message translates to:
  /// **'Lưu ghi chú'**
  String get s2306_noteSave;

  /// S23.06-chat author and time of a note.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {time}'**
  String s2306_noteBy(String name, String time);

  /// S23.06-chat menu entry: nobody handles the thread any more.
  ///
  /// In vi, this message translates to:
  /// **'Nhả hội thoại'**
  String get s2306_release;

  /// S23.06-chat menu entry, sheet title and red button.
  ///
  /// In vi, this message translates to:
  /// **'Đóng hội thoại'**
  String get s2306_close;

  /// S23.06-chat close sheet.
  ///
  /// In vi, this message translates to:
  /// **'Khách nhắn lại thì hội thoại tự mở lại.'**
  String get s2306_closeBody;

  /// S23.06-chat close sheet: do not close.
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get s2306_keep;

  /// be#201 S29.16 title, and its row in Hồ sơ.
  ///
  /// In vi, this message translates to:
  /// **'Đóng góp của tôi'**
  String get s2916_title;

  /// be#201 Hồ sơ row: walks still on the phone.
  ///
  /// In vi, this message translates to:
  /// **'{n} bản chưa gửi xong trên máy này'**
  String s2916_entryPending(int n);

  /// be#201 S29.16 status: waits for the user.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi'**
  String get s2916_stCandidate;

  /// be#201 S29.16 status: waits for the network.
  ///
  /// In vi, this message translates to:
  /// **'Chờ mạng'**
  String get s2916_stQueued;

  /// be#201 S29.16 status: the server refused the content.
  ///
  /// In vi, this message translates to:
  /// **'Cần sửa'**
  String get s2916_stNeedsFix;

  /// be#201 S29.16 status: the session ended before it was sent.
  ///
  /// In vi, this message translates to:
  /// **'Chờ đăng nhập lại'**
  String get s2916_stPausedAuth;

  /// be#201 S29.16 status.
  ///
  /// In vi, this message translates to:
  /// **'Đang xử lý'**
  String get s2916_stProcessing;

  /// be#201 S29.16 status.
  ///
  /// In vi, this message translates to:
  /// **'Đang kiểm tra'**
  String get s2916_stNeedsReview;

  /// be#201 S29.16 status.
  ///
  /// In vi, this message translates to:
  /// **'Đã lên bản đồ'**
  String get s2916_stPublished;

  /// be#201 S29.16 status.
  ///
  /// In vi, this message translates to:
  /// **'Không đạt'**
  String get s2916_stRejected;

  /// be#201 S29.16 status.
  ///
  /// In vi, this message translates to:
  /// **'Đã gỡ'**
  String get s2916_stRemoved;

  /// be#201 S29.16 kind of a walk.
  ///
  /// In vi, this message translates to:
  /// **'Điểm mới'**
  String get s2916_kindNew;

  /// be#201 S29.16 kind of a walk.
  ///
  /// In vi, this message translates to:
  /// **'Bổ sung'**
  String get s2916_kindFill;

  /// be#201 S29.16 kind of a walk (refine_border).
  ///
  /// In vi, this message translates to:
  /// **'Sửa ranh giới'**
  String get s2916_kindBorder;

  /// be#201 S29.16 row of a new spot without a name yet.
  ///
  /// In vi, this message translates to:
  /// **'Điểm chưa đặt tên'**
  String get s2916_unnamed;

  /// be#201 S29.16 row line: kind and length or date.
  ///
  /// In vi, this message translates to:
  /// **'{kind} · {detail}'**
  String s2916_meta(String kind, String detail);

  /// be#201 S29.16 days left before an unsent walk is deleted.
  ///
  /// In vi, this message translates to:
  /// **'Tự xoá sau {n} ngày'**
  String s2916_expires(int n);

  /// be#201 S29.16 removed walk whose reward was taken back.
  ///
  /// In vi, this message translates to:
  /// **'Lần giảm giá của điểm này đã thu lại.'**
  String get s2916_rewardRevoked;

  /// be#201 S29.16 opens the spot that already covers the place.
  ///
  /// In vi, this message translates to:
  /// **'Xem điểm'**
  String get s2916_openSpot;

  /// be#201 S29.16 rejected fill: opens the map of the spot.
  ///
  /// In vi, this message translates to:
  /// **'Mở bản đồ'**
  String get s2916_openMap;

  /// be#201 S29.16 row menu tooltip.
  ///
  /// In vi, this message translates to:
  /// **'Tuỳ chọn'**
  String get s2916_menu;

  /// be#201 S29.16 reward card.
  ///
  /// In vi, this message translates to:
  /// **'Bạn có {n} lần giảm giá'**
  String s2916_rewardTitle(int n);

  /// be#201 S29.16 reward card.
  ///
  /// In vi, this message translates to:
  /// **'Mỗi lần bằng phí nền tảng của một đơn, tự trừ ở đơn đặt lịch kế tiếp.'**
  String get s2916_rewardBody;

  /// be#201 S29.16-feeoff reward card.
  ///
  /// In vi, this message translates to:
  /// **'Dùng được khi ứng dụng bắt đầu thu phí. Không hết hạn.'**
  String get s2916_rewardFeeOff;

  /// be#201 S29.16-empty.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa góp đường đi nào.'**
  String get s2916_emptyTitle;

  /// be#201 S29.16-empty.
  ///
  /// In vi, this message translates to:
  /// **'Mở bản đồ điểm chụp và đi bộ quanh đó; khi có đoạn dùng được, app sẽ hỏi bạn.'**
  String get s2916_emptyBody;

  /// be#201 S29.16-empty: opens the switch in S22.03.
  ///
  /// In vi, this message translates to:
  /// **'Bật góp đường đi'**
  String get s2916_enable;

  /// be#201 S29.16 the sent walks did not load; tap to retry.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được phần đã gửi. Thử lại'**
  String get s2916_sentError;

  /// be#201 S29.16 the next page did not load; tap to retry.
  ///
  /// In vi, this message translates to:
  /// **'Không tải thêm được. Thử lại'**
  String get s2916_moreError;

  /// be#201 S29.02-walk title.
  ///
  /// In vi, this message translates to:
  /// **'Nơi này chưa có đường đi trên bản đồ'**
  String get s2902_walkNoPath;

  /// be#201 S29.02-walk title.
  ///
  /// In vi, this message translates to:
  /// **'Nơi này chưa có ranh giới trên bản đồ'**
  String get s2902_walkNoBorder;

  /// be#201 S29.02-walk title.
  ///
  /// In vi, this message translates to:
  /// **'Nơi này chưa có ranh giới và đường đi trên bản đồ'**
  String get s2902_walkNoBoth;

  /// be#201 S29.02-walk body.
  ///
  /// In vi, this message translates to:
  /// **'Mở bản đồ khi đi quanh đây, app sẽ giúp bạn bổ sung.'**
  String get s2902_walkBody;

  /// be#201 S29.02-walk button, opens S29.07.
  ///
  /// In vi, this message translates to:
  /// **'Mở bản đồ'**
  String get s2902_walkOpen;

  /// be#201 S29.02 label of a spot made from a user walk.
  ///
  /// In vi, this message translates to:
  /// **'Do cộng đồng thêm'**
  String get s2902_community;

  /// be#201 S29.02 text action, opens the report sheet.
  ///
  /// In vi, this message translates to:
  /// **'Báo sai thông tin'**
  String get s2902_report;

  /// be#201 S20 report sheet title for a photo spot.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo điểm chụp'**
  String get reportTitleSpot;

  /// S23 button under a queue: the next page.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm'**
  String get s23_more;

  /// S23 a part of the queue could not be read; what is shown is not all.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được hết danh sách.'**
  String get s23_partial;

  /// S23 queue tab with the number of items.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {count}'**
  String s23_tab(String name, int count);

  /// S23 row title: who and how much.
  ///
  /// In vi, this message translates to:
  /// **'{name} · {amount}'**
  String s23_nameAmount(String name, String amount);

  /// S23 an instant, HH:mm dd/MM Vietnamese time.
  ///
  /// In vi, this message translates to:
  /// **'{time} {date}'**
  String s23_dateTime(String time, String date);

  /// S23 detail label.
  ///
  /// In vi, this message translates to:
  /// **'Trạng thái'**
  String get s23_status;

  /// S23 detail label.
  ///
  /// In vi, this message translates to:
  /// **'Tạo lúc'**
  String get s23_createdAt;

  /// S23 the gateway's own code under an error, to quote to someone.
  ///
  /// In vi, this message translates to:
  /// **'Mã lỗi: {code}'**
  String s23_code(String code);

  /// S23.02 tab.
  ///
  /// In vi, this message translates to:
  /// **'Chờ duyệt'**
  String get s2302_tabApproval;

  /// S23.02 tab.
  ///
  /// In vi, this message translates to:
  /// **'Tạm giữ'**
  String get s2302_tabHold;

  /// S23.02 tab.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi'**
  String get s2302_tabFailed;

  /// S23.02 empty tab.
  ///
  /// In vi, this message translates to:
  /// **'Không có khoản chi nào chờ duyệt'**
  String get s2302_emptyApproval;

  /// S23.02 empty tab.
  ///
  /// In vi, this message translates to:
  /// **'Không có khoản chi nào đang tạm giữ'**
  String get s2302_emptyHold;

  /// S23.02 empty tab.
  ///
  /// In vi, this message translates to:
  /// **'Không có khoản chi nào bị lỗi'**
  String get s2302_emptyFailed;

  /// S23.02 payee without a profile name.
  ///
  /// In vi, this message translates to:
  /// **'Người nhận chưa có tên'**
  String get s2302_noName;

  /// S23.02 label.
  ///
  /// In vi, this message translates to:
  /// **'Lần chi đầu'**
  String get s2302_flagFirst;

  /// S23.02 label.
  ///
  /// In vi, this message translates to:
  /// **'Tên chờ đối chiếu'**
  String get s2302_flagName;

  /// S23.02 label.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi nhiều lần'**
  String get s2302_flagFailures;

  /// S23.02 label: the new account is still locked.
  ///
  /// In vi, this message translates to:
  /// **'Vừa đổi tài khoản'**
  String get s2302_flagLocked;

  /// S23.02 label.
  ///
  /// In vi, this message translates to:
  /// **'Cần người thứ hai duyệt'**
  String get s2302_flagSecond;

  /// S23.02 body of the dashboard card.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt chi, tiếp tục và chạy lại cần so sánh kỹ và đăng nhập lại.'**
  String get s2302_dashboard;

  /// S23.02 payout state.
  ///
  /// In vi, this message translates to:
  /// **'Chờ chi'**
  String get s2302_statusPending;

  /// S23.02 payout state.
  ///
  /// In vi, this message translates to:
  /// **'Chờ duyệt'**
  String get s2302_statusApproval;

  /// S23.02 payout state.
  ///
  /// In vi, this message translates to:
  /// **'Tạm giữ'**
  String get s2302_statusHold;

  /// S23.02 payout state.
  ///
  /// In vi, this message translates to:
  /// **'Đang xử lý'**
  String get s2302_statusProcessing;

  /// S23.02 payout state.
  ///
  /// In vi, this message translates to:
  /// **'Đã chi'**
  String get s2302_statusPaid;

  /// S23.02 payout state.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi'**
  String get s2302_statusFailed;

  /// S23.02, S23.03 a state this app version does not know.
  ///
  /// In vi, this message translates to:
  /// **'Không rõ'**
  String get s2302_statusOther;

  /// S23.02 detail label; the value has the last four digits only.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản'**
  String get s2302_account;

  /// S23.02 detail label of the warnings.
  ///
  /// In vi, this message translates to:
  /// **'Lưu ý'**
  String get s2302_flags;

  /// S23.02 detail label.
  ///
  /// In vi, this message translates to:
  /// **'Lý do tạm giữ'**
  String get s2302_holdReason;

  /// S23.02 hold reason of the system.
  ///
  /// In vi, this message translates to:
  /// **'Hệ thống tạm giữ sau nhiều lần chi lỗi'**
  String get s2302_holdFailures;

  /// S23.02 hold reason of the system.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản bị khoá hẳn'**
  String get s2302_holdAccount;

  /// S23.02 detail label.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi lần trước'**
  String get s2302_failure;

  /// S23.02, S23.03 the gateway refused.
  ///
  /// In vi, this message translates to:
  /// **'Cổng thanh toán từ chối'**
  String get s2302_failureGateway;

  /// S23.02, S23.03 the bank refused the account.
  ///
  /// In vi, this message translates to:
  /// **'Ngân hàng từ chối'**
  String get s2302_failureBank;

  /// S23.02 detail heading.
  ///
  /// In vi, this message translates to:
  /// **'Các khoản ({count})'**
  String s2302_items(int count);

  /// S23.02 one booking or ticket in the payout.
  ///
  /// In vi, this message translates to:
  /// **'Khoản {index}'**
  String s2302_item(int index);

  /// S23.02 part of an item.
  ///
  /// In vi, this message translates to:
  /// **'Gộp {amount}'**
  String s2302_gross(String amount);

  /// S23.02 part of an item.
  ///
  /// In vi, this message translates to:
  /// **'hoa hồng {amount}'**
  String s2302_fee(String amount);

  /// S23.02 part of an item.
  ///
  /// In vi, this message translates to:
  /// **'thuế {amount}'**
  String s2302_tax(String amount);

  /// S23.02 part of an item: a reward paid by the platform.
  ///
  /// In vi, this message translates to:
  /// **'thưởng {amount}'**
  String s2302_reward(String amount);

  /// S23.02 totals label.
  ///
  /// In vi, this message translates to:
  /// **'Tổng gộp'**
  String get s2302_total;

  /// S23.02 totals label.
  ///
  /// In vi, this message translates to:
  /// **'Hoa hồng'**
  String get s2302_totalFee;

  /// S23.02 totals label.
  ///
  /// In vi, this message translates to:
  /// **'Thuế khấu trừ'**
  String get s2302_totalTax;

  /// S23.02 totals label.
  ///
  /// In vi, this message translates to:
  /// **'Thực nhận'**
  String get s2302_totalNet;

  /// S23.02 button on the detail and red button in the sheet.
  ///
  /// In vi, this message translates to:
  /// **'Tạm giữ'**
  String get s2302_hold;

  /// S23.02-hold sheet title.
  ///
  /// In vi, this message translates to:
  /// **'Tạm giữ {amount} của {name}?'**
  String s2302_holdTitle(String amount, String name);

  /// S23.02-hold sheet title, payee without a name.
  ///
  /// In vi, this message translates to:
  /// **'Tạm giữ {amount}?'**
  String s2302_holdTitleNoName(String amount);

  /// S23.02-hold sheet body.
  ///
  /// In vi, this message translates to:
  /// **'Khoản này không được chi cho tới khi có người tiếp tục trên dashboard.'**
  String get s2302_holdBody;

  /// S23.02-hold reason chip; also fills the reason.
  ///
  /// In vi, this message translates to:
  /// **'Tên tài khoản không khớp'**
  String get s2302_reasonName;

  /// S23.02-hold reason chip; also fills the reason.
  ///
  /// In vi, this message translates to:
  /// **'Nghi gian lận'**
  String get s2302_reasonFraud;

  /// S23.02-hold reason chip; also fills the reason.
  ///
  /// In vi, this message translates to:
  /// **'Đang có khiếu nại'**
  String get s2302_reasonDispute;

  /// S23.02-hold reason chip; fills nothing.
  ///
  /// In vi, this message translates to:
  /// **'Khác'**
  String get s2302_reasonOther;

  /// S23.02 after a hold.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạm giữ'**
  String get s2302_held;

  /// S23.02 the payout could not be held any more.
  ///
  /// In vi, this message translates to:
  /// **'Khoản này vừa đổi trạng thái'**
  String get s2302_changed;

  /// S23.03 tab.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi'**
  String get s2303_tabFailed;

  /// S23.03 tab.
  ///
  /// In vi, this message translates to:
  /// **'Chờ lâu'**
  String get s2303_tabWaiting;

  /// S23.03 empty tab.
  ///
  /// In vi, this message translates to:
  /// **'Không có khoản hoàn nào bị lỗi'**
  String get s2303_emptyFailed;

  /// S23.03 empty tab.
  ///
  /// In vi, this message translates to:
  /// **'Không có khoản hoàn nào chờ lâu'**
  String get s2303_emptyWaiting;

  /// S23.03 customer without a name.
  ///
  /// In vi, this message translates to:
  /// **'Khách chưa rõ tên'**
  String get s2303_noName;

  /// S23.03 body of the dashboard card.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại và ghi nhận hoàn thủ công.'**
  String get s2303_dashboard;

  /// S23.03 state.
  ///
  /// In vi, this message translates to:
  /// **'Khách chưa chọn tài khoản nhận'**
  String get s2303_awaiting;

  /// S23.03 state.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có kết quả từ cổng thanh toán'**
  String get s2303_pending;

  /// S23.03 state.
  ///
  /// In vi, this message translates to:
  /// **'Đã hoàn'**
  String get s2303_done;

  /// S23.03 state.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn lỗi'**
  String get s2303_failed;

  /// S23.03 failure, and an empty destination.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tài khoản nhận'**
  String get s2303_noDestination;

  /// S23.03 what was paid for.
  ///
  /// In vi, this message translates to:
  /// **'đơn chụp'**
  String get s2303_subjectBooking;

  /// S23.03 what was paid for.
  ///
  /// In vi, this message translates to:
  /// **'vé'**
  String get s2303_subjectTicket;

  /// S23.03 what was paid for.
  ///
  /// In vi, this message translates to:
  /// **'Chụp ngay'**
  String get s2303_subjectInstant;

  /// S23.03 what was paid for.
  ///
  /// In vi, this message translates to:
  /// **'chuyển khoản chưa khớp'**
  String get s2303_subjectTransfer;

  /// S23.03 what was paid for.
  ///
  /// In vi, this message translates to:
  /// **'phí xác minh'**
  String get s2303_subjectVerification;

  /// S23.03 detail label.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn cho'**
  String get s2303_subject;

  /// S23.03 detail label.
  ///
  /// In vi, this message translates to:
  /// **'Số tiền'**
  String get s2303_amount;

  /// S23.03 under the amount.
  ///
  /// In vi, this message translates to:
  /// **'{percent}% số đã trả'**
  String s2303_percent(int percent);

  /// S23.03 detail label.
  ///
  /// In vi, this message translates to:
  /// **'Lý do'**
  String get s2303_reason;

  /// S23.03 refund without a reason.
  ///
  /// In vi, this message translates to:
  /// **'Không ghi lý do'**
  String get s2303_noReason;

  /// S23.03 reason.
  ///
  /// In vi, this message translates to:
  /// **'Khách chuyển thừa'**
  String get s2303_reasonOverpaid;

  /// S23.03 reason.
  ///
  /// In vi, this message translates to:
  /// **'Khách chuyển thiếu, khoản đã hết hạn'**
  String get s2303_reasonUnderpaid;

  /// S23.03 reason.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển khoản đến muộn'**
  String get s2303_reasonLate;

  /// S23.03 reason.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển khoản trùng'**
  String get s2303_reasonExtra;

  /// S23.03 reason.
  ///
  /// In vi, this message translates to:
  /// **'Đã trả nhưng đơn đã hết hạn'**
  String get s2303_reasonDraft;

  /// S23.03 reason.
  ///
  /// In vi, this message translates to:
  /// **'Thợ không nhận đơn'**
  String get s2303_reasonProvider;

  /// S23.03 reason.
  ///
  /// In vi, this message translates to:
  /// **'Chuyển khoản chưa khớp'**
  String get s2303_reasonUnmatched;

  /// S23.03 detail label.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi'**
  String get s2303_failure;

  /// S23.03 detail label.
  ///
  /// In vi, this message translates to:
  /// **'Số lần gửi'**
  String get s2303_attempts;

  /// S23.03 how many times it was sent.
  ///
  /// In vi, this message translates to:
  /// **'{count, plural, =0{Chưa gửi lần nào} other{{count} lần}}'**
  String s2303_attemptCount(int count);

  /// S23.03 detail label.
  ///
  /// In vi, this message translates to:
  /// **'Lần cuối'**
  String get s2303_lastAttempt;

  /// S23.03 detail label; the value has the last four digits only.
  ///
  /// In vi, this message translates to:
  /// **'Nơi nhận'**
  String get s2303_destination;

  /// S23.04 tab.
  ///
  /// In vi, this message translates to:
  /// **'Danh tính'**
  String get s2304_tabIdentity;

  /// S23.04 tab.
  ///
  /// In vi, this message translates to:
  /// **'Doanh nghiệp'**
  String get s2304_tabBusiness;

  /// S23.04 empty tab.
  ///
  /// In vi, this message translates to:
  /// **'Không có ai chờ xác minh danh tính'**
  String get s2304_emptyIdentity;

  /// S23.04 empty tab.
  ///
  /// In vi, this message translates to:
  /// **'Không có studio nào chờ xác minh doanh nghiệp'**
  String get s2304_emptyBusiness;

  /// S23.04 provider without a name.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tên hiển thị'**
  String get s2304_noName;

  /// S23.04 which submission this is.
  ///
  /// In vi, this message translates to:
  /// **'lần {count}'**
  String s2304_attempt(int count);

  /// S23.04 warning.
  ///
  /// In vi, this message translates to:
  /// **'Trùng tài khoản'**
  String get s2304_duplicate;

  /// S23.04 red label: hours past the 24-hour target.
  ///
  /// In vi, this message translates to:
  /// **'{hours, plural, =0{Quá hạn · dưới 1 giờ} other{Quá hạn · {hours} giờ}}'**
  String s2304_late(int hours);

  /// S23.04 body of the dashboard card.
  ///
  /// In vi, this message translates to:
  /// **'Giấy tờ tuỳ thân không mở trên điện thoại.'**
  String get s2304_dashboard;

  /// S23.05 tab of open reports while their number is not known.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở'**
  String get s2305_tabOpen;

  /// S23.05 tab of open reports.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở · {count}'**
  String s2305_tabOpenCount(int count);

  /// S23.05 tab of the reports decided in the last 30 days.
  ///
  /// In vi, this message translates to:
  /// **'Đã xử lý'**
  String get s2305_tabHandled;

  /// S23.05 empty open tab.
  ///
  /// In vi, this message translates to:
  /// **'Không có báo cáo nào đang mở'**
  String get s2305_emptyOpen;

  /// S23.05 empty handled tab.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có báo cáo nào được xử lý trong 30 ngày qua'**
  String get s2305_emptyHandled;

  /// S23.05 under a list with more pages.
  ///
  /// In vi, this message translates to:
  /// **'Tải thêm'**
  String get s2305_more;

  /// S23.05 kind of reported content.
  ///
  /// In vi, this message translates to:
  /// **'Người dùng'**
  String get s2305_typeUser;

  /// S23.05 kind of reported content.
  ///
  /// In vi, this message translates to:
  /// **'Bài viết'**
  String get s2305_typePost;

  /// S23.05 kind of reported content.
  ///
  /// In vi, this message translates to:
  /// **'Tin nhắn'**
  String get s2305_typeMessage;

  /// S23.05 kind of reported content.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện'**
  String get s2305_typeEvent;

  /// S23.05 kind of reported content.
  ///
  /// In vi, this message translates to:
  /// **'Việc đăng'**
  String get s2305_typeJob;

  /// S23.05 kind of reported content.
  ///
  /// In vi, this message translates to:
  /// **'Tin tuyển'**
  String get s2305_typeRecruitPost;

  /// S23.05 kind of reported content.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm'**
  String get s2305_typeSpot;

  /// S23.05 kind of reported content this app does not know.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung'**
  String get s2305_typeUnknown;

  /// S23.05 a post or message and whose it is.
  ///
  /// In vi, this message translates to:
  /// **'{type} của {name}'**
  String s2305_typeOf(String type, String name);

  /// S23.05-detail title.
  ///
  /// In vi, this message translates to:
  /// **'{type} bị báo'**
  String s2305_detailTitle(String type);

  /// S23.05 how many people reported it.
  ///
  /// In vi, this message translates to:
  /// **'{count} người báo'**
  String s2305_reporters(int count);

  /// S23.05 row, second line; reason is the one most people gave.
  ///
  /// In vi, this message translates to:
  /// **'{count} người báo · {reason}'**
  String s2305_summary(int count, String reason);

  /// S23.05 row of the handled tab, dd/MM.
  ///
  /// In vi, this message translates to:
  /// **'Xử lý {date}'**
  String s2305_handledOn(String date);

  /// S23.05 short reason of a report or lock.
  ///
  /// In vi, this message translates to:
  /// **'Lừa đảo'**
  String get s2305_reasonScam;

  /// S23.05 short reason of a report or lock.
  ///
  /// In vi, this message translates to:
  /// **'Quấy rối'**
  String get s2305_reasonHarassment;

  /// S23.05 short reason of a report or lock.
  ///
  /// In vi, this message translates to:
  /// **'Spam'**
  String get s2305_reasonSpam;

  /// S23.05 short reason of a report or lock.
  ///
  /// In vi, this message translates to:
  /// **'Nhạy cảm'**
  String get s2305_reasonInappropriate;

  /// S23.05 short reason of a report or lock.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh lấy cắp'**
  String get s2305_reasonStolen;

  /// S23.05 short reason of a report or lock.
  ///
  /// In vi, this message translates to:
  /// **'Giả mạo'**
  String get s2305_reasonImpersonation;

  /// S23.05 short reason of a lock.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản giả'**
  String get s2305_reasonFake;

  /// S23.05 short reason of a report or lock.
  ///
  /// In vi, this message translates to:
  /// **'Khác'**
  String get s2305_reasonOther;

  /// S23.05-detail over the content, dd/MM HH:mm.
  ///
  /// In vi, this message translates to:
  /// **'Báo lần đầu {time}'**
  String s2305_reportedAt(String time);

  /// S23.05-detail when the report kept no text or photo.
  ///
  /// In vi, this message translates to:
  /// **'Không có trích nội dung'**
  String get s2305_noExcerpt;

  /// S23.05-detail screen reader text of the photo.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh của nội dung bị báo'**
  String get s2305_photo;

  /// S23.05-detail when the content was deleted or taken down.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung này không còn trong ứng dụng'**
  String get s2305_gone;

  /// S23.05-detail over the content as it is now, when it changed after the report.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung hiện tại'**
  String get s2305_now;

  /// S23.05-detail loads the messages around the reported one; every look is logged.
  ///
  /// In vi, this message translates to:
  /// **'Xem 5 tin trước và sau'**
  String get s2305_context;

  /// S23.05-detail heading of the loaded messages.
  ///
  /// In vi, this message translates to:
  /// **'5 tin trước và sau'**
  String get s2305_contextTitle;

  /// S23.05-detail mark on the reported message among the others.
  ///
  /// In vi, this message translates to:
  /// **'Tin bị báo'**
  String get s2305_contextReported;

  /// S23.05-detail in place of a removed message.
  ///
  /// In vi, this message translates to:
  /// **'Tin nhắn đã bị gỡ'**
  String get s2305_contextRemoved;

  /// S23.05-detail in place of a photo message.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi ảnh'**
  String get s2305_contextImage;

  /// S23.05-detail in place of a location message.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi vị trí'**
  String get s2305_contextLocation;

  /// S23.05-detail sender or reporter whose account is gone.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản không còn'**
  String get s2305_contextUnknownSender;

  /// S23.05-detail label of the owner's account.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản'**
  String get s2305_account;

  /// S23.05-detail when the content has no known owner.
  ///
  /// In vi, this message translates to:
  /// **'Không rõ tài khoản'**
  String get s2305_accountGone;

  /// S23.05-detail owner and age of the account.
  ///
  /// In vi, this message translates to:
  /// **'{name} · tạo {days} ngày trước'**
  String s2305_accountAge(String name, int days);

  /// S23.05-detail owner whose account is younger than a day.
  ///
  /// In vi, this message translates to:
  /// **'{name} · tạo hôm nay'**
  String s2305_accountToday(String name);

  /// S23.05-detail note under the owner.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác minh'**
  String get s2305_verified;

  /// S23.05-detail note under the owner.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xác minh'**
  String get s2305_notVerified;

  /// S23.05-detail label: how often the account was dealt with.
  ///
  /// In vi, this message translates to:
  /// **'Đã xử lý'**
  String get s2305_prior;

  /// S23.05-detail how often the account was dealt with.
  ///
  /// In vi, this message translates to:
  /// **'{count} lần'**
  String s2305_priorCount(int count);

  /// S23.05-detail when the owner is locked without an end.
  ///
  /// In vi, this message translates to:
  /// **'Đang bị khoá'**
  String get s2305_locked;

  /// S23.05-detail when the owner is locked, dd/MM.
  ///
  /// In vi, this message translates to:
  /// **'Đang bị khoá tới {date}'**
  String s2305_lockedUntil(String date);

  /// S23.05-detail mark on a reporter whose account is younger than 7 days.
  ///
  /// In vi, this message translates to:
  /// **'tài khoản mới'**
  String get s2305_newAccount;

  /// S23.05-detail of a handled report, dd/MM HH:mm.
  ///
  /// In vi, this message translates to:
  /// **'Đã xử lý lúc {time}'**
  String s2305_decided(String time);

  /// S23.05-detail text of the dashboard card for an event.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ sự kiện làm trên dashboard.'**
  String get s2305_eventDashboard;

  /// S23.05-detail text of the dashboard card for an unknown kind.
  ///
  /// In vi, this message translates to:
  /// **'Ứng dụng chưa xử lý được loại nội dung này.'**
  String get s2305_unknownDashboard;

  /// S23.05-detail button that opens the reason for dismissing.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ qua'**
  String get s2305_dismiss;

  /// S23.05-detail main button.
  ///
  /// In vi, this message translates to:
  /// **'Xử lý vi phạm'**
  String get s2305_act;

  /// S23.05-act heading and button when dismissing.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ qua báo cáo'**
  String get s2305_dismissTitle;

  /// S23.05-act what dismissing does.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung vẫn hiện như cũ.'**
  String get s2305_dismissBody;

  /// S23.05-act heading.
  ///
  /// In vi, this message translates to:
  /// **'Xử lý vi phạm của {name}'**
  String s2305_actTitle(String name);

  /// S23.05-act choice and red button.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ nội dung'**
  String get s2305_takedown;

  /// S23.05-act choice and red button.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ và khoá {days} ngày'**
  String s2305_takedownLock(int days);

  /// S23.05-act choice and red button for a reported user.
  ///
  /// In vi, this message translates to:
  /// **'Khoá {days} ngày'**
  String s2305_lock(int days);

  /// S23.05-act what a lock does.
  ///
  /// In vi, this message translates to:
  /// **'Không dùng được tài khoản trong {days} ngày'**
  String s2305_lockBody(int days);

  /// S23.05-act what taking down a message does.
  ///
  /// In vi, this message translates to:
  /// **'Tin nhắn không còn hiện với hai bên'**
  String get s2305_takedownMessage;

  /// S23.05-act what taking down a post does.
  ///
  /// In vi, this message translates to:
  /// **'Bài không còn trên bảng tin và hồ sơ'**
  String get s2305_takedownPost;

  /// S23.05-act what taking down a job or recruit post does.
  ///
  /// In vi, this message translates to:
  /// **'Tin được đóng, các báo giá hoặc đơn đang chờ cũng đóng'**
  String get s2305_takedownListing;

  /// S23.05-act over the reasons of a lock.
  ///
  /// In vi, this message translates to:
  /// **'Lý do khoá'**
  String get s2305_lockReason;

  /// S23.05 toast.
  ///
  /// In vi, this message translates to:
  /// **'Đã bỏ qua báo cáo'**
  String get s2305_doneDismiss;

  /// S23.05 toast.
  ///
  /// In vi, this message translates to:
  /// **'Đã gỡ nội dung'**
  String get s2305_doneTakedown;

  /// S23.05 toast.
  ///
  /// In vi, this message translates to:
  /// **'Đã gỡ và khoá {days} ngày'**
  String s2305_doneTakedownLock(int days);

  /// S23.05 toast for a reported user.
  ///
  /// In vi, this message translates to:
  /// **'Đã khoá {days} ngày'**
  String s2305_doneLock(int days);

  /// S23.05-act when the owner may not be locked from the phone.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản này xử lý trên dashboard'**
  String get s2305_accountDashboard;

  /// S23 when someone else was first or the item is gone.
  ///
  /// In vi, this message translates to:
  /// **'Vừa được xử lý'**
  String get s23_handledElsewhere;

  /// S23 when the server says the item is not for this action.
  ///
  /// In vi, this message translates to:
  /// **'Việc này làm trên dashboard.'**
  String get s23_notEligible;

  /// S23 button of an item that is gone.
  ///
  /// In vi, this message translates to:
  /// **'Về danh sách'**
  String get s23_backToList;

  /// S23 closes an action sheet.
  ///
  /// In vi, this message translates to:
  /// **'Huỷ'**
  String get s23_cancel;

  /// S23 on a file the phone cannot show; text, not a button.
  ///
  /// In vi, this message translates to:
  /// **'Mở trên dashboard'**
  String get s23_openOnDashboard;

  /// S23 screen reader text of a private file; nothing is loaded before the tap.
  ///
  /// In vi, this message translates to:
  /// **'Mở {name}'**
  String s23_openFile(String name);

  /// S23.07 title.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt giải thưởng'**
  String get s2307_title;

  /// S23.07 position in the walk, in the header.
  ///
  /// In vi, this message translates to:
  /// **'{index}/{total}'**
  String s2307_counter(int index, int total);

  /// S23.07 empty queue, and after the last award.
  ///
  /// In vi, this message translates to:
  /// **'Không còn giải nào chờ duyệt'**
  String get s2307_empty;

  /// S23.07 heading: competition and year.
  ///
  /// In vi, this message translates to:
  /// **'{competition} {year}'**
  String s2307_name(String competition, String year);

  /// S23.07 the work the award was for, after category and result.
  ///
  /// In vi, this message translates to:
  /// **'bài \"{title}\"'**
  String s2307_work(String title);

  /// S23.07 label of the photographer who claims the award.
  ///
  /// In vi, this message translates to:
  /// **'Người khai'**
  String get s2307_applicant;

  /// S23.07 under the applicant.
  ///
  /// In vi, this message translates to:
  /// **'{count} giải đã duyệt'**
  String s2307_approvedCount(int count);

  /// S23.07 label of the proofs.
  ///
  /// In vi, this message translates to:
  /// **'Minh chứng'**
  String get s2307_proofs;

  /// S23.07 number of proofs.
  ///
  /// In vi, this message translates to:
  /// **'{files} tệp · {links} liên kết'**
  String s2307_proofCount(int files, int links);

  /// S23.07 name of a proof file.
  ///
  /// In vi, this message translates to:
  /// **'Tệp {index}'**
  String s2307_proofFile(int index);

  /// S23.07 SnackBar.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được liên kết'**
  String get s2307_linkFailed;

  /// S23.07 card: this approval reaches the artist tier.
  ///
  /// In vi, this message translates to:
  /// **'Giải thứ {count}'**
  String s2307_nth(int count);

  /// S23.07 card, the applicant is verified.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt giải này thì hạng nhiếp ảnh gia được cấp.'**
  String get s2307_tierVerified;

  /// S23.07 card, the applicant is not verified yet.
  ///
  /// In vi, this message translates to:
  /// **'Hạng nhiếp ảnh gia sẽ được cấp khi danh tính đã xác minh.'**
  String get s2307_tierUnverified;

  /// S23.07 button and title of its sheet.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get s2307_reject;

  /// S23.07 button and title of its sheet.
  ///
  /// In vi, this message translates to:
  /// **'Cần bổ sung'**
  String get s2307_needsInfo;

  /// S23.07 main button.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt'**
  String get s2307_approve;

  /// S23.07 label of the reason: the photographer reads it.
  ///
  /// In vi, this message translates to:
  /// **'Lý do gửi cho thợ'**
  String get s2307_noteLabel;

  /// S23.07 sheet confirm button.
  ///
  /// In vi, this message translates to:
  /// **'Gửi'**
  String get s2307_send;

  /// S23.07 sheet: do not send.
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get s2307_cancel;

  /// S23.07 asked once per award before approving.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa mở minh chứng nào'**
  String get s2307_unseenTitle;

  /// S23.07 same sheet.
  ///
  /// In vi, this message translates to:
  /// **'Bạn vẫn muốn duyệt giải này?'**
  String get s2307_unseenBody;

  /// S23.07 same sheet, confirm.
  ///
  /// In vi, this message translates to:
  /// **'Vẫn duyệt'**
  String get s2307_unseenOk;

  /// S23.07 same sheet, go back.
  ///
  /// In vi, this message translates to:
  /// **'Xem lại'**
  String get s2307_unseenKeep;

  /// S23.07 SnackBar.
  ///
  /// In vi, this message translates to:
  /// **'Đã duyệt giải'**
  String get s2307_approved;

  /// S23.07 SnackBar.
  ///
  /// In vi, this message translates to:
  /// **'Đã yêu cầu bổ sung'**
  String get s2307_needsInfoDone;

  /// S23.07 SnackBar.
  ///
  /// In vi, this message translates to:
  /// **'Đã từ chối giải'**
  String get s2307_rejected;

  /// S23.07 SnackBar: the award was skipped.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không thể duyệt giải của mình'**
  String get s2307_own;

  /// S23.07 the network was lost and the server has no decision.
  ///
  /// In vi, this message translates to:
  /// **'Chưa gửi được. Bạn thử lại nhé.'**
  String get s2307_notSent;

  /// S23.07 in place of the buttons on an approved award.
  ///
  /// In vi, this message translates to:
  /// **'Thu hồi làm trên dashboard'**
  String get s2307_undoOnWeb;

  /// S23.07 goes to the next award without a decision.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp'**
  String get s2307_next;

  /// S23.01 first tab, before its number is known.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở'**
  String get s2301_tabOpen;

  /// S23.01 first tab.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở · {count}'**
  String s2301_tabOpenCount(int count);

  /// S23.01 second tab: decided in the last 30 days.
  ///
  /// In vi, this message translates to:
  /// **'Đã xử lý'**
  String get s2301_tabResolved;

  /// S23.01 empty first tab.
  ///
  /// In vi, this message translates to:
  /// **'Không còn khiếu nại nào đang mở'**
  String get s2301_emptyOpen;

  /// S23.01 empty second tab.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có khiếu nại nào vừa xử lý'**
  String get s2301_emptyResolved;

  /// S23.01 how long an open dispute has waited, in hours.
  ///
  /// In vi, this message translates to:
  /// **'Chờ quyết định · {hours} giờ'**
  String s2301_waiting(int hours);

  /// S23.01 an open dispute older than 72 hours.
  ///
  /// In vi, this message translates to:
  /// **'Quá hạn · {hours} giờ'**
  String s2301_overdue(int hours);

  /// S23.01 a decided dispute.
  ///
  /// In vi, this message translates to:
  /// **'Đã xử lý · {when}'**
  String s2301_resolvedAt(String when);

  /// S23.01 badge.
  ///
  /// In vi, this message translates to:
  /// **'Chờ hỗ trợ trả lời'**
  String get s2301_awaitingStaff;

  /// S23.01 badge: 24 hours without a word from the provider.
  ///
  /// In vi, this message translates to:
  /// **'Thợ chưa phản hồi'**
  String get s2301_providerSilent;

  /// S23.01 the customer's reason; lower-cased by the app.
  ///
  /// In vi, this message translates to:
  /// **'Khách báo: {reason}'**
  String s2301_reason(String reason);

  /// S23.01 the customer.
  ///
  /// In vi, this message translates to:
  /// **'Khách: {name}'**
  String s2301_partyCustomer(String name);

  /// S23.01 the provider.
  ///
  /// In vi, this message translates to:
  /// **'Thợ: {name}'**
  String s2301_partyProvider(String name);

  /// S23.01 section heading.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả của khách'**
  String get s2301_description;

  /// S23.01 section heading.
  ///
  /// In vi, this message translates to:
  /// **'Bằng chứng'**
  String get s2301_evidence;

  /// S23.01 name of one evidence image.
  ///
  /// In vi, this message translates to:
  /// **'bằng chứng {index}'**
  String s2301_evidenceName(int index);

  /// S23.01 section heading; read only.
  ///
  /// In vi, this message translates to:
  /// **'Tiền từng mốc'**
  String get s2301_money;

  /// S23.01 first milestone.
  ///
  /// In vi, this message translates to:
  /// **'Mốc chụp'**
  String get s2301_milestoneShoot;

  /// S23.01 second milestone.
  ///
  /// In vi, this message translates to:
  /// **'Mốc giao ảnh'**
  String get s2301_milestoneDelivery;

  /// S23.01 a payment without milestones (tickets).
  ///
  /// In vi, this message translates to:
  /// **'Toàn bộ'**
  String get s2301_milestoneWhole;

  /// S23.01 milestone state.
  ///
  /// In vi, this message translates to:
  /// **'Đang tạm giữ'**
  String get s2301_stateHeld;

  /// S23.01 milestone state.
  ///
  /// In vi, this message translates to:
  /// **'Tạm giữ vì khiếu nại'**
  String get s2301_stateDisputed;

  /// S23.01 milestone state: released, not paid out yet.
  ///
  /// In vi, this message translates to:
  /// **'Đã thả cho thợ'**
  String get s2301_stateReleased;

  /// S23.01 milestone state.
  ///
  /// In vi, this message translates to:
  /// **'Đã chuyển cho thợ'**
  String get s2301_statePaidOut;

  /// S23.01 milestone state.
  ///
  /// In vi, this message translates to:
  /// **'Đã hoàn cho khách'**
  String get s2301_stateRefunded;

  /// S23.01 under the milestones.
  ///
  /// In vi, this message translates to:
  /// **'Đã hoàn trước đó: {amount}'**
  String s2301_alreadyRefunded(String amount);

  /// S23.01 section heading of a decided dispute.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả'**
  String get s2301_outcome;

  /// S23.01 decision.
  ///
  /// In vi, this message translates to:
  /// **'Trả hết cho thợ'**
  String get s2301_outcomeRelease;

  /// S23.01 decision.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn hết cho khách'**
  String get s2301_outcomeRefund;

  /// S23.01 decision.
  ///
  /// In vi, this message translates to:
  /// **'Chia: hoàn khách {percent}%'**
  String s2301_outcomeSplit(int percent);

  /// S23.01 amount label.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn cho khách'**
  String get s2301_toCustomer;

  /// S23.01 amount label.
  ///
  /// In vi, this message translates to:
  /// **'Trả cho thợ'**
  String get s2301_toProvider;

  /// S23.01 when the dispute was decided.
  ///
  /// In vi, this message translates to:
  /// **'Lúc'**
  String get s2301_decidedAt;

  /// S23.01 the note of the decision.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú'**
  String get s2301_note;

  /// S23.01 a decision waits for its second approval.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ người thứ hai duyệt'**
  String get s2301_secondApproval;

  /// S23.01 card "Làm trên dashboard".
  ///
  /// In vi, this message translates to:
  /// **'Thả, hoàn hoặc chia tiền cần xem đủ bằng chứng của hai bên.'**
  String get s2301_dashboardBody;

  /// S23.01 main button: the dispute's support thread.
  ///
  /// In vi, this message translates to:
  /// **'Trao đổi'**
  String get s2301_talk;

  /// S23.01 opens the thread with a draft; nothing is sent by itself.
  ///
  /// In vi, this message translates to:
  /// **'Xin thêm bằng chứng'**
  String get s2301_askEvidence;

  /// S23.01 draft of the evidence request, edited before it is sent; both sides read it.
  ///
  /// In vi, this message translates to:
  /// **'Chào bạn, để xem xét khiếu nại này, Hỗ trợ cần thêm bằng chứng như ảnh, tin nhắn đã thoả thuận hoặc link ảnh đã giao. Bạn gửi vào đây giúp mình nhé.'**
  String get s2301_evidenceDraft;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
