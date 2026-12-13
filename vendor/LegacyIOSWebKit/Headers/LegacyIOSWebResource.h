// LegacyIOSWebResource, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSWEBRESOURCE_H
#define LEGACY_IOS_LEGACYIOSWEBRESOURCE_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSWebResource : NSObject <NSCoding, NSCopying>

@property (nonatomic, readonly, copy) NSData * data;
@property (nonatomic, readonly, assign) NSURL * URL;
@property (nonatomic, readonly, copy) NSString * MIMEType;
@property (nonatomic, readonly, copy) NSString * textEncodingName;
@property (nonatomic, readonly, copy) NSString * frameName;

- (void)_ignoreWhenUnarchiving;
- (id)_initWithData:(id)arg1 URL:(id)arg2 MIMEType:(id)arg3 textEncodingName:(id)arg4 frameName:(id)arg5 response:(id)arg6 copyData:(BOOL)arg7;
- (id)_initWithData:(id)arg1 URL:(id)arg2 response:(id)arg3;
- (id)_suggestedFilename;
- (id)_response;
- (id)_stringValue;
- (id)_initWithCoreResource:(void *)arg1;
- (id)init;
- (id)initWithData:(id)arg1 URL:(id)arg2 MIMEType:(id)arg3 textEncodingName:(id)arg4 frameName:(id)arg5;
- (id)initWithCoder:(id)arg1;
- (void)encodeWithCoder:(id)arg1;
- (void)dealloc;
- (id)copyWithZone:(NSZone *)arg1;
- (id)description;
@end

#endif
