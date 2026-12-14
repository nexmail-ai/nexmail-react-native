const fs = require('fs');
const path = require('path');
const {
  AndroidConfig,
  withAndroidManifest,
  withDangerousMod,
  withEntitlementsPlist,
} = require('expo/config-plugins');

const ICON = 'nexmail_push_icon';
const ICON_SETTING = 'com.google.firebase.messaging.default_notification_icon';

/**
 * Adds the Push Notifications capability on iOS and, when `androidIcon` is given,
 * the notification icon on Android: a white shape on a clear background, 96 by 96.
 */
module.exports = function withNexmailPush(config, { androidIcon } = {}) {
  config = withEntitlementsPlist(config, (config) => {
    // Xcode and EAS turn this into "production" for a store build.
    config.modResults['aps-environment'] ??= 'development';
    return config;
  });
  if (!androidIcon) return config;

  config = withDangerousMod(config, [
    'android',
    (config) => {
      const { projectRoot, platformProjectRoot } = config.modRequest;
      const folder = path.join(platformProjectRoot, 'app/src/main/res/drawable-xxxhdpi');
      fs.mkdirSync(folder, { recursive: true });
      fs.copyFileSync(path.resolve(projectRoot, androidIcon), path.join(folder, `${ICON}.png`));
      return config;
    },
  ]);
  return withAndroidManifest(config, (config) => {
    AndroidConfig.Manifest.addMetaDataItemToMainApplication(
      AndroidConfig.Manifest.getMainApplicationOrThrow(config.modResults),
      ICON_SETTING,
      `@drawable/${ICON}`,
      'resource',
    );
    return config;
  });
};
