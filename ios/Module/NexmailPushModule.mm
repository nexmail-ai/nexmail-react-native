#import "NexmailPushModule.h"
#import <UIKit/UIKit.h>

// The Swift class in ios/Bridge, written out here because CocoaPods and Swift
// Package Manager put its generated header in different places.
@interface NexmailBridge : NSObject
+ (void)launched;
+ (void)initializeWithAppKey:(NSString *)appKey
                 clearsBadge:(BOOL)clearsBadge
                     onError:(void (^)(NSDictionary<NSString *, id> *))onError;
+ (void)loginWithUserId:(NSString *)userId signature:(nullable NSString *)signature email:(nullable NSString *)email;
+ (void)logout;
+ (void)identifyWithFirstName:(nullable NSString *)firstName
                     lastName:(nullable NSString *)lastName
                   properties:(NSString *)properties;
+ (void)trackWithName:(NSString *)name properties:(NSString *)properties value:(nullable NSNumber *)value;
+ (void)requestPermission:(void (^)(BOOL))done;
+ (void)listen:(nullable void (^)(NSDictionary<NSString *, id> *))onOpened;
@end

@implementation NexmailPushModule {
  BOOL _listens;
}

+ (void)load {
  [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidFinishLaunchingNotification
                                                    object:nil
                                                     queue:nil
                                                usingBlock:^(NSNotification *_) {
                                                  [NexmailBridge launched];
                                                }];
}

+ (NSString *)moduleName {
  return @"NexmailPush";
}

- (void)initialize:(NSString *)appKey clearsBadge:(BOOL)clearsBadge {
  __weak __typeof(self) weakSelf = self;
  [NexmailBridge initializeWithAppKey:appKey
                          clearsBadge:clearsBadge
                              onError:^(NSDictionary *error) {
                                [weakSelf emitOnError:error];
                              }];
}

- (void)login:(NSString *)userId signature:(NSString *_Nullable)signature email:(NSString *_Nullable)email {
  [NexmailBridge loginWithUserId:userId signature:signature email:email];
}

- (void)logout {
  [NexmailBridge logout];
}

- (void)identify:(NSString *_Nullable)firstName
        lastName:(NSString *_Nullable)lastName
      properties:(NSString *)properties {
  [NexmailBridge identifyWithFirstName:firstName lastName:lastName properties:properties];
}

- (void)track:(NSString *)name properties:(NSString *)properties value:(NSNumber *)value {
  [NexmailBridge trackWithName:name properties:properties value:value];
}

- (void)requestPermission:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject {
  [NexmailBridge requestPermission:^(BOOL allowed) {
    resolve(@(allowed));
  }];
}

- (void)listen:(BOOL)on {
  _listens = on;
  if (!on) {
    [NexmailBridge listen:nil];
    return;
  }
  __weak __typeof(self) weakSelf = self;
  [NexmailBridge listen:^(NSDictionary *tap) {
    [weakSelf emitOnOpened:tap];
  }];
}

// JavaScript reloads: a tap from here on waits for the next one.
- (void)invalidate {
  if (_listens) {
    [self listen:NO];
  }
}

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params {
  return std::make_shared<facebook::react::NativeNexmailPushSpecJSI>(params);
}

@end
