// LWKDownloadItem.
#import "LWKDownloadItem.h"

enum {
    LWKDownloadStateQueued = 0,
    LWKDownloadStateDownloading = 1,
    LWKDownloadStateCompleted = 2,
    LWKDownloadStateFailed = 3,
    LWKDownloadStateCancelled = 4
};

@implementation LWKDownloadItem

@synthesize identifier = _identifier;
@synthesize URL = _URL;
@synthesize filename = _filename;
@synthesize destinationPath = _destinationPath;
@synthesize temporaryPath = _temporaryPath;
@synthesize errorDescription = _errorDescription;
@synthesize receivedBytes = _receivedBytes;
@synthesize expectedBytes = _expectedBytes;
@synthesize state = _state;
@synthesize connection = _connection;
@synthesize fileHandle = _fileHandle;

- (id)initWithDictionary:(id)dictionary
{
    self = [super init];
    if (self) {
        [self setIdentifier:[dictionary objectForKey:@"Identifier"]];
        [self setURL:[NSURL URLWithString:[dictionary objectForKey:@"URL"]]];
        [self setFilename:[dictionary objectForKey:@"Filename"]];
        [self setDestinationPath:[dictionary objectForKey:@"DestinationPath"]];
        [self setReceivedBytes:[[dictionary objectForKey:@"ReceivedBytes"] longLongValue]];
        [self setExpectedBytes:[[dictionary objectForKey:@"ExpectedBytes"] longLongValue]];
        [self setState:(int)[[dictionary objectForKey:@"State"] integerValue]];
        [self setErrorDescription:[dictionary objectForKey:@"Error"]];
        // a download cannot resume across launches, anything unfinished is failed
        if ([self state] == LWKDownloadStateDownloading || [self state] == LWKDownloadStateQueued) {
            [self setState:LWKDownloadStateFailed];
            [self setErrorDescription:@"Interrupted before completion"];
        }
    }
    return self;
}

- (id)dictionaryRepresentation
{
    NSMutableDictionary *dictionary = [NSMutableDictionary dictionary];

    if (_identifier != nil)
        [dictionary setObject:_identifier forKey:@"Identifier"];
    if (_URL != nil)
        [dictionary setObject:[_URL absoluteString] forKey:@"URL"];
    if (_filename != nil)
        [dictionary setObject:_filename forKey:@"Filename"];
    if (_destinationPath != nil)
        [dictionary setObject:_destinationPath forKey:@"DestinationPath"];
    if (_errorDescription != nil)
        [dictionary setObject:_errorDescription forKey:@"Error"];
    [dictionary setObject:[NSNumber numberWithLongLong:_receivedBytes] forKey:@"ReceivedBytes"];
    [dictionary setObject:[NSNumber numberWithLongLong:_expectedBytes] forKey:@"ExpectedBytes"];
    [dictionary setObject:[NSNumber numberWithInteger:_state] forKey:@"State"];
    return dictionary;
}

- (float)progress
{
    float value;

    if (_state == LWKDownloadStateCompleted)
        return 1.0f;
    if (_expectedBytes <= 0)
        return 0.0f;
    value = (float)((double)_receivedBytes / (double)_expectedBytes);
    if (value > 1.0f)
        value = 1.0f;
    return value;
}

- (NSString *)stateDescription
{
    switch (_state) {
    case LWKDownloadStateQueued:
        return @"Queued";
    case LWKDownloadStateDownloading:
        if (_expectedBytes <= 0)
            return [NSString stringWithFormat:@"Downloading — %.1f MB", (double)_receivedBytes / 1048576.0];
        return [NSString stringWithFormat:@"%.0f%% — %.1f / %.1f MB",
                [self progress] * 100.0f,
                (double)_receivedBytes / 1048576.0,
                (double)_expectedBytes / 1048576.0];
    case LWKDownloadStateCompleted:
        return @"Completed";
    case LWKDownloadStateFailed:
        if ([_errorDescription length] == 0)
            return @"Failed";
        return [NSString stringWithFormat:@"Failed — %@", _errorDescription];
    case LWKDownloadStateCancelled:
        return @"Cancelled";
    default:
        return @"Unknown";
    }
}

- (void)dealloc
{
    [_connection cancel];
    [_fileHandle closeFile];
    [_identifier release];
    [_URL release];
    [_filename release];
    [_destinationPath release];
    [_temporaryPath release];
    [_errorDescription release];
    [_connection release];
    [_fileHandle release];
    [super dealloc];
}

@end
