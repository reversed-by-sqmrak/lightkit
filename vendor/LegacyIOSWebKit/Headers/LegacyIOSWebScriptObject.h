// LegacyIOSWebScriptObject, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBSCRIPTOBJECT_H
#define LEGACY_IOS_LEGACYIOSWEBSCRIPTOBJECT_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebScriptObject : NSObject

- (id)objectAtIndex:(unsigned int)arg1;
- (void)_setImp:(struct JSObject *)arg1 originRootObject:(void *)arg2 rootObject:(void *)arg3;
- (void)_setOriginRootObject:(void *)arg1 andRootObject:(void *)arg2;
- (id)_initWithJSObject:(struct JSObject *)arg1 originRootObject:(void *)arg2 rootObject:(void *)arg3;
- (struct JSObject *)_imp;
- (BOOL)_hasImp;
- (void *)_rootObject;
- (void *)_originRootObject;
- (BOOL)_isSafeScript;
- (JSContextRef)_globalContextRef;
- (void)release;
- (void)dealloc;
- (id)callWebScriptMethod:(id)arg1 withArguments:(id)arg2;
- (id)evaluateWebScript:(id)arg1;
- (void)setValue:(id)arg1 forKey:(id)arg2;
- (id)valueForKey:(id)arg1;
- (void)removeWebScriptKey:(id)arg1;
- (BOOL)hasWebScriptKey:(id)arg1;
- (id)stringRepresentation;
- (id)webScriptValueAtIndex:(unsigned int)arg1;
- (void)setWebScriptValueAtIndex:(unsigned int)arg1 value:(id)arg2;
- (void)setException:(id)arg1;
- (JSObjectRef)JSObject;

+ (void)initialize;
+ (id)scriptObjectForJSObject:(JSObjectRef)arg1 originRootObject:(void *)arg2 rootObject:(void *)arg3;
+ (BOOL)throwException:(id)arg1;
@end

#endif
