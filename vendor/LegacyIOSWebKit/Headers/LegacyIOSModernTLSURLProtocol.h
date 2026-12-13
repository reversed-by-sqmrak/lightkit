// LegacyIOSModernTLSURLProtocol, generated from the LegacyIOSWebKit dylib metadata
#ifndef LEGACY_IOS_LEGACYIOSMODERNTLSURLPROTOCOL_H
#define LEGACY_IOS_LEGACYIOSMODERNTLSURLPROTOCOL_H

#import "LegacyIOSWebKitTypes.h"

@interface LegacyIOSModernTLSURLProtocol : NSURLProtocol

- (id)initWithRequest:(id)arg1 cachedResponse:(id)arg2 client:(id)arg3;
- (void)dealloc;
- (BOOL)isCancelled;
- (void)trackActiveSocket:(int)arg1;
- (void)markDiagnosticPhase:(unsigned char)arg1;
- (int)handleProgressWithDownloadTotal:(long long)arg1 downloaded:(long long)arg2 uploadTotal:(long long)arg3 uploaded:(long long)arg4;
- (void)reportTransferProgress;
- (id)callbackModesForCurrentThread;
- (id)caBundlePath;
- (void)deliverFailure:(id)arg1;
- (void)storeCookiesFromValues:(id)arg1 responseURL:(id)arg2;
- (void)deliverResponseEvent:(id)arg1;
- (void)deliverRedirectEvent:(id)arg1;
- (void)deliverData:(id)arg1;
- (void)deliverFinish;
- (BOOL)dispatchSelector:(SEL)arg1 withObject:(id)arg2;
- (void)deliverCachedResponse:(id)arg1;
- (void)abandonAssetCacheWrite;
- (void)appendAssetCacheBytes:(void *)arg1 length:(unsigned long)arg2;
- (void)prepareAssetCacheWrite;
- (void)finishAssetCacheWrite;
- (BOOL)deliverAssetCacheEntryIfAvailable;
- (void)startLoading;
- (void)stopLoading;
- (void)resetResponseState;
- (void)addResponseHeaderName:(id)arg1 value:(id)arg2;
- (BOOL)completeResponseHeaderBlock;
- (unsigned long)consumeHeaderBytes:(char *)arg1 length:(unsigned long)arg2;
- (unsigned long)consumeBodyBytes:(void *)arg1 length:(unsigned long)arg2;
- (BOOL)flushPendingBodyData;
- (unsigned long)consumeRequestBodyBytes:(void *)arg1 length:(unsigned long)arg2;
- (void)captureActiveTLS;
- (BOOL)appendCurlHeader:(id)arg1 toList:(struct curl_slist * *)arg2;
- (BOOL)copyRequestHeaders:(struct curl_slist * *)arg1;
- (void)runTransfer;

+ (BOOL)canInitWithRequest:(id)arg1;
+ (id)canonicalRequestForRequest:(id)arg1;
@end

#endif
