#import <Flutter/Flutter.h>
#import <Foundation/Foundation.h>
#import <AttribioTestLibrary/ATLTestLibrary.h>

@interface AttribioCommandExecutor : NSObject<AttribioCommandDelegate>

- (id)initWithMethodChannel:(FlutterMethodChannel *)channel;
- (void)executeCommand:(NSString *)className
            methodName:(NSString *)methodName
            parameters:(NSString *)jsonParameters;

@end
