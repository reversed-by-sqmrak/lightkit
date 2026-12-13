// LWKDownloadItem.
#import "LWKCommon.h"

@interface LWKDownloadItem : NSObject
{
    NSString * _identifier;
    NSURL * _URL;
    NSString * _filename;
    NSString * _destinationPath;
    NSString * _temporaryPath;
    NSString * _errorDescription;
    long long _receivedBytes;
    long long _expectedBytes;
    int _state;
    NSURLConnection * _connection;
    NSFileHandle * _fileHandle;
}
@property (nonatomic, copy) NSString * identifier;
@property (nonatomic, retain) NSURL * URL;
@property (nonatomic, copy) NSString * filename;
@property (nonatomic, copy) NSString * destinationPath;
@property (nonatomic, copy) NSString * temporaryPath;
@property (nonatomic, copy) NSString * errorDescription;
@property (nonatomic) long long receivedBytes;
@property (nonatomic) long long expectedBytes;
@property (nonatomic) int state;
@property (nonatomic, retain) NSURLConnection * connection;
@property (nonatomic, retain) NSFileHandle * fileHandle;
@property (nonatomic, readonly) float progress;
@property (nonatomic, copy, readonly) NSString * stateDescription;
- (id)initWithDictionary:(id)arg1;
- (id)dictionaryRepresentation;
- (void)dealloc;
@end
