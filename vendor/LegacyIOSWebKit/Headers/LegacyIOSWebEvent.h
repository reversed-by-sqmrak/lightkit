// LegacyIOSWebEvent, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBEVENT_H
#define LEGACY_IOS_LEGACYIOSWEBEVENT_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebEvent : NSObject

@property (nonatomic, readonly, assign) int type;
@property (nonatomic, readonly, assign) double timestamp;
@property (nonatomic, readonly, assign) CGPoint locationInWindow;
@property (nonatomic, readonly, retain) NSString * characters;
@property (nonatomic, readonly, retain) NSString * charactersIgnoringModifiers;
@property (nonatomic, readonly, assign) unsigned int modifierFlags;
@property (nonatomic, readonly, assign, getter=isKeyRepeating) BOOL keyRepeating;
@property (nonatomic, readonly, retain) NSString * inputManagerHint;
@property (nonatomic, readonly, assign) unsigned int keyboardFlags;
@property (nonatomic, readonly, assign) unsigned short keyCode;
@property (nonatomic, readonly, assign, getter=isTabKey) BOOL tabKey;
@property (nonatomic, readonly, assign) float deltaX;
@property (nonatomic, readonly, assign) float deltaY;
@property (nonatomic, readonly, assign) unsigned int touchCount;
@property (nonatomic, readonly, retain) NSArray * touchLocations;
@property (nonatomic, readonly, retain) NSArray * touchIdentifiers;
@property (nonatomic, readonly, retain) NSArray * touchPhases;
@property (nonatomic, readonly, assign) BOOL isGesture;
@property (nonatomic, readonly, assign) float gestureScale;
@property (nonatomic, readonly, assign) float gestureRotation;
@property (nonatomic, assign) BOOL wasHandled;

- (id)initWithMouseEventType:(int)arg1 timeStamp:(double)arg2 location:(CGPoint)arg3;
- (id)initWithMouseEventType:(int)arg1 timeStamp:(double)arg2 location:(CGPoint)arg3 modifiers:(unsigned int)arg4;
- (id)initWithScrollWheelEventWithTimeStamp:(double)arg1 location:(CGPoint)arg2 deltaX:(float)arg3 deltaY:(float)arg4;
- (id)initWithTouchEventType:(int)arg1 timeStamp:(double)arg2 location:(CGPoint)arg3 modifiers:(unsigned int)arg4 touchCount:(unsigned int)arg5 touchLocations:(id)arg6 touchIdentifiers:(id)arg7 touchPhases:(id)arg8 isGesture:(BOOL)arg9 gestureScale:(float)arg10 gestureRotation:(float)arg11;
- (id)initWithKeyEventType:(int)arg1 timeStamp:(double)arg2 characters:(id)arg3 charactersIgnoringModifiers:(id)arg4 modifiers:(unsigned int)arg5 isRepeating:(BOOL)arg6 withFlags:(unsigned int)arg7 withInputManagerHint:(id)arg8 keyCode:(unsigned short)arg9 isTabKey:(BOOL)arg10;
- (void)dealloc;
- (id)_typeDescription;
- (id)_modiferFlagsDescription;
- (id)_touchLocationsDescription:(id)arg1;
- (id)_touchIdentifiersDescription;
- (id)_touchPhaseDescription:(int)arg1;
- (id)_touchPhasesDescription;
- (id)_eventDescription;
- (id)description;

+ (unsigned int)modifierFlags;
@end

#endif
