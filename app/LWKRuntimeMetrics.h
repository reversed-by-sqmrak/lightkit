// startup checkpoints the app logs once each, see LIBDiagnostics
#import <Foundation/Foundation.h>

void LWKRuntimeMetricsStart(void);
void LWKRuntimeMetricsRecordCheckpoint(unsigned int checkpoint);
void LWKRuntimeMetricsFlush(void);
NSString *LWKRuntimeCheckpointName(unsigned int checkpoint);
unsigned long long LWKRuntimeResidentMemoryBytes(void);
