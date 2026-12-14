#import <Foundation/Foundation.h>
#import "AttribioCommandExecutor.h"

@interface AttribioCommandExecutor ()

@property(nonatomic, weak) FlutterMethodChannel *channel;

@end

@implementation AttribioCommandExecutor
- (id)initWithMethodChannel:(FlutterMethodChannel *)channel {
    self = [super init];
    if (self == nil) {
        return nil;
    }
    
    NSLog(@"Initializing Test Library with Method Channel ...");
    self.channel = channel;
    return self;
}

- (void)executeCommand:(NSString *)className
            methodName:(NSString *)methodName
            parameters:(NSString *)jsonParameters {
    NSLog(@"executeCommand className: %@, methodName: %@, parameters: %@", className, methodName, jsonParameters);
    NSMutableDictionary *methodParams = [[NSMutableDictionary alloc] init];
    [methodParams setObject:className forKey:@"className"];
    [methodParams setObject:methodName forKey:@"methodName"];
    [methodParams setObject:jsonParameters forKey:@"jsonParameters"];
    [self.channel invokeMethod:@"ykt-test-execute" arguments:methodParams];
}

@end
