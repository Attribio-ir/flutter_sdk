#import <Flutter/Flutter.h>
#if __has_include(<Flutter/FlutterSceneLifeCycle.h>)
#import <Flutter/FlutterSceneLifeCycle.h>
#define ATTRIBIO_FLUTTER_HAS_SCENE_LIFECYCLE 1
#endif

@interface AttribioSdk : NSObject<FlutterPlugin, FlutterApplicationLifeCycleDelegate
#if ATTRIBIO_FLUTTER_HAS_SCENE_LIFECYCLE
, FlutterSceneLifeCycleDelegate
#endif
>
@end
