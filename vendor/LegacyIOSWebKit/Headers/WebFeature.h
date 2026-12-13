// WebFeature, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_WEBFEATURE_H
#define LEGACY_IOS_WEBFEATURE_H

#import "LegacyIOSWebKitTypes.h"

@interface WebFeature : NSObject

@property (nonatomic, readonly, copy) NSString * key;
@property (nonatomic, readonly, copy) NSString * preferenceKey;
@property (nonatomic, readonly, copy) NSString * name;
@property (nonatomic, readonly, assign) unsigned int status;
@property (nonatomic, readonly, assign) unsigned int category;
@property (nonatomic, readonly, copy) NSString * details;
@property (nonatomic, readonly, assign) BOOL defaultValue;
@property (nonatomic, readonly, assign, getter=isHidden) BOOL hidden;

- (id)initWithKey:(id)arg1 preferenceKey:(id)arg2 name:(id)arg3 status:(unsigned int)arg4 category:(unsigned int)arg5 details:(id)arg6 defaultValue:(BOOL)arg7 hidden:(BOOL)arg8;
- (void)dealloc;
- (id)description;
@end

#endif
