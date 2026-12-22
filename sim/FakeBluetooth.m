// Mac simulado: troca o Bluetooth do sistema por fones de mentira, para testar o app de verdade sem nenhum fone.
// Entra no app por DYLD_INSERT_LIBRARIES (só nos testes; não vai no DMG). Lê os fones de $SIM e anota em $SIM_LOG cada comando recebido.
// Cada fone: name, address, proto; opcionais: vid, pid, paired, connected, rssi, chip, mute (não diz quem é), hidden (serviços só após consulta).
#import <CoreBluetooth/CoreBluetooth.h>
#import <IOBluetooth/IOBluetooth.h>
#import <objc/runtime.h>

static NSMutableArray *keep;                       // nada aqui é liberado: as classes do sistema não esperam objetos criados assim
static id make(Class c) { id o = [c alloc]; [keep addObject:o]; return o; }
static void later(double s, dispatch_block_t b) { dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(s * NSEC_PER_SEC)), dispatch_get_main_queue(), b); }
static NSData *hex(NSString *s) { NSMutableData *d = [NSMutableData data]; for (NSUInteger i = 0; i + 1 < s.length; i += 2) { unsigned v; [[NSScanner scannerWithString:[s substringWithRange:NSMakeRange(i, 2)]] scanHexInt:&v]; uint8_t b = v; [d appendBytes:&b length:1]; } return d; }

// ---------- o fone: entende os comandos e responde como o de verdade ----------
@interface Phone : NSObject { @public NSDictionary *cfg; char state; }
- (NSArray<NSData *> *)reply:(NSData *)data;
@end
@implementation Phone
- (BOOL)on:(char)m { return state == m; }
- (NSData *)address { return hex([cfg[@"address"] stringByReplacingOccurrencesOfString:@":" withString:@""]); }
static uint16_t crc16(const uint8_t *p, NSUInteger n) { uint16_t c = 0; while (n--) { c ^= *p++ << 8; for (int i = 0; i < 8; i++) c = c & 0x8000 ? c << 1 ^ 0x1021 : c << 1; } return c; }
static NSData *bytes(int n, const uint8_t *p) { return [NSData dataWithBytes:p length:n]; }
#define B(...) bytes(sizeof((uint8_t[]){__VA_ARGS__}), (uint8_t[]){__VA_ARGS__})
- (NSArray<NSData *> *)reply:(NSData *)data {
    const uint8_t *f = data.bytes; NSString *p = cfg[@"proto"]; NSMutableString *h = [NSMutableString string];
    for (NSUInteger i = 0; i < data.length; i++) [h appendFormat:@"%02X", f[i]];
    FILE *log = fopen(getenv("SIM_LOG"), "a"); fprintf(log, "%s %s\n", [cfg[@"address"] UTF8String], h.UTF8String); fclose(log);
    const uint8_t *a = self.address.bytes; BOOL mute = [cfg[@"mute"] boolValue];
    if ([p isEqual:@"jbl"] || [p isEqual:@"jblold"]) {
        if (f[1] == 0x11) { if (mute) return @[]; NSMutableData *d = [B(0xAA, 0x12, 29) mutableCopy]; [d increaseLengthBy:16]; [d appendData:B(0x00, 0x21, 1, 80, a[5], a[4], a[3], a[2], a[1], a[0], 1, 2, 3)]; return @[d]; }
        if (f[1] == 0x91 && f[3] == 0x10) { state = f[5] ? 'n' : f[7] ? 'a' : f[9] ? 't' : 'o'; return @[]; }
        if (f[1] == 0x91 && f[3] == 0x13) { state = 'o'; return @[]; }
        if (f[1] == 0x91) return @[B(0xAA, 0x91, 7, 0x12, 1, [self on:'n'], 2, [self on:'a'], 3, [self on:'t'])];
        if (f[1] == 0x31) { state = f[3] ? 'n' : state == 'n' ? 'o' : state; return @[]; }
        if (f[1] == 0x32) { state = f[3] == 2 ? 'a' : f[3] == 1 ? 't' : state == 'n' ? 'n' : 'o'; return @[]; }
        return @[B(0xAA, 0x22, 5, 0x30, [self on:'n'], state == 't' ? 1 : state == 'a' ? 2 : 0, 0, 0)];
    }
    if ([p isEqual:@"jbl4"]) {
        if (f[2] == 2) { state = f[12] < 0x80 ? 'o' : f[8] == 0x18 ? 'n' : f[8] == 0x19 ? 'a' : 't'; return @[B(0, 0xDD, 2, 0, 1, 0, 2, 0, 0, 0)]; }
        if (f[8] == 0x0A) return mute ? @[] : @[B(0, 0xDD, 1, 0, 1, 0, 12, 0, 0, 0, 0x0A, 0, 6, 0, a[0], a[1], a[2], a[3], a[4], a[5])];
        return @[B(0, 0xDD, 1, 0, 2, 0, 7, 0, 0, 0, 0x18, 0, 1, 0, [self on:'n'] << 7 | 3), B(0, 0xDD, 1, 0, 2, 1, 10, 0, 0x19, 0, 1, 0, [self on:'a'] << 7, 0x1A, 0, 1, 0, [self on:'t'] << 7)];
    }
    NSData *r = nil;
    if ([p isEqual:@"airoha"]) {
        NSString *chip = cfg[@"chip"] ?: @"AB1568"; int first = [chip hasPrefix:@"AB155"] ? 5 : 9;
        if (f[5] == 0x0A) { NSMutableData *d = [B(0x05, 0x5B, chip.length + 4, 0, 0x00, 0x0A, chip.length, 0) mutableCopy]; [d appendData:[chip dataUsingEncoding:NSASCIIStringEncoding]]; r = d; }
        else if (f[5] == 0x0E) { state = f[7] == 0x0B ? 'o' : f[8] == 1 ? 'n' : f[8] == first ? 't' : 'a'; r = B(0x05, 0x5B, 4, 0, 0x06, 0x0E, 0, f[7]); }
        else r = B(0x05, 0x5B, 8, 0, 0x01, 0x09, 5, 0, 0, state == 'o' ? 0 : state == 'n' ? 1 : state == 't' ? first : first + 1, 0, 0);
    } else if ([p isEqual:@"haylou"]) {
        if (f[4] == 8) { state = "onp?d"[f[10]]; r = B(0xAA, 0xBB, 0xCC, 0, 8, 0, 2, 0, f[7], 0xDD, 0xEE, 0xFF); }
        else r = B(0xAA, 0xBB, 0xCC, 0, 9, 0, 8, 0, f[7], 2, 3, 1, 2, 9, strchr("onp?d", state) - "onp?d", 0xDD, 0xEE, 0xFF);
    } else {
        if (f[3] == 0x78) { state = "onad"[f[4]]; return @[]; }
        uint8_t s[17] = {0x61}; s[13] = strchr("onad", state) - "onad"; uint16_t c = crc16(s, 17);
        NSMutableData *d = [B(0xFD, 19, 0) mutableCopy]; [d appendBytes:s length:17]; [d appendData:B(c & 255, c >> 8, 0xDD)]; r = d;
    }
    NSMutableData *all = [B(0x00) mutableCopy]; [all appendData:r]; NSMutableArray *parts = [NSMutableArray array];   // canal clássico: chega em pedaços
    for (NSUInteger i = 0; i < all.length; i += 5) [parts addObject:[all subdataWithRange:NSMakeRange(i, MIN(5, all.length - i))]];
    return parts;
}
@end
static NSArray<Phone *> *phones;

// ---------- Bluetooth clássico ----------
@interface FakeElement : IOBluetoothSDPDataElement { @public NSNumber *n; } @end
@implementation FakeElement - (NSNumber *)getNumberValue { return n; } @end
@interface FakeRecord : IOBluetoothSDPServiceRecord { @public Phone *phone; } @end
@implementation FakeRecord
- (IOBluetoothSDPDataElement *)getAttributeDataElement:(BluetoothSDPServiceAttributeID)i {
    FakeElement *e = make(FakeElement.class); e->n = i == 0x0201 ? phone->cfg[@"vid"] : i == 0x0202 ? phone->cfg[@"pid"] : nil; return e->n ? e : nil;
}
- (IOReturn)getRFCOMMChannelID:(BluetoothRFCOMMChannelID *)i { *i = 7; return kIOReturnSuccess; }
@end
@interface FakeChannel : IOBluetoothRFCOMMChannel { @public Phone *phone; __unsafe_unretained id to; } @end
@implementation FakeChannel
- (IOReturn)writeSync:(void *)d length:(UInt16)n {
    double t = 0.02;
    for (NSData *part in [phone reply:[NSData dataWithBytes:d length:n]]) { later(t, ^{ if (self->to) [self->to rfcommChannelData:self data:(void *)part.bytes length:part.length]; }); t += 0.005; }
    return kIOReturnSuccess;
}
- (IOReturn)closeChannel { to = nil; return kIOReturnSuccess; }
@end
@interface FakeDevice : IOBluetoothDevice { @public Phone *phone; BOOL asked; } @end
@implementation FakeDevice
- (NSString *)name { return phone->cfg[@"name"]; }
- (NSString *)addressString { return [[phone->cfg[@"address"] lowercaseString] stringByReplacingOccurrencesOfString:@":" withString:@"-"]; }
- (BOOL)isConnected { return [phone->cfg[@"connected"] boolValue]; }
- (IOReturn)openConnection { return kIOReturnSuccess; }
- (IOReturn)performSDPQuery:(id)t { asked = YES; later(0.1, ^{ [t sdpQueryComplete:self status:kIOReturnSuccess]; }); return kIOReturnSuccess; }
- (IOBluetoothSDPServiceRecord *)getServiceRecordForUUID:(IOBluetoothSDPUUID *)u {
    if ([phone->cfg[@"hidden"] boolValue] && !asked) return nil;
    NSDictionary *channel = @{@"haylou": @"0000FD3D00001000800000805F9B34FB", @"samsung": @"2E73A4AD332D41FC90E216BEF06523F2", @"airoha": @"00000000000000000099AABBCCDDEEFF"};
    NSData *mine = hex(channel[phone->cfg[@"proto"]] ?: @"");
    BOOL ok = [u isEqualToData:hex(@"1200")] ? phone->cfg[@"vid"] != nil : mine.length && [u isEqualToData:mine];
    if (!ok) return nil;
    FakeRecord *r = make(FakeRecord.class); r->phone = phone; return r;
}
- (IOReturn)openRFCOMMChannelAsync:(IOBluetoothRFCOMMChannel **)c withChannelID:(BluetoothRFCOMMChannelID)i delegate:(id)d {
    FakeChannel *ch = make(FakeChannel.class); ch->phone = phone; ch->to = d; *c = ch;
    later(0.05, ^{ [d rfcommChannelOpenComplete:ch status:i == 7 ? kIOReturnSuccess : kIOReturnError]; }); return kIOReturnSuccess;
}
@end
static NSArray *pairedDevices(id self, SEL s) {
    static NSMutableArray *all;
    if (!all) { all = [NSMutableArray array]; for (Phone *p in phones) if ([p->cfg[@"paired"] boolValue]) { FakeDevice *d = make(FakeDevice.class); d->phone = p; [all addObject:d]; } }
    return all;
}

// ---------- Bluetooth LE ----------
#define UU(n) [CBUUID UUIDWithString:@"65786365-6c70-6f69-6e74-2e636f6d000" n]
@interface FakePeripheral : CBPeripheral { @public Phone *phone; NSUUID *uid; CBPeripheralState st; CBMutableService *svc; CBMutableCharacteristic *rx; __unsafe_unretained id to; } @end
@implementation FakePeripheral
- (NSUUID *)identifier { return uid; }
- (NSString *)name { return nil; }
- (CBPeripheralState)state { return st; }
- (id)delegate { return to; }
- (void)setDelegate:(id)d { to = d; }
- (NSArray *)services { return svc ? @[svc] : nil; }
- (void)discoverServices:(NSArray *)u { later(0.05, ^{ [self->to peripheral:self didDiscoverServices:nil]; }); }
- (void)discoverCharacteristics:(NSArray *)u forService:(CBService *)s { later(0.05, ^{ [self->to peripheral:self didDiscoverCharacteristicsForService:s error:nil]; }); }
- (void)setNotifyValue:(BOOL)v forCharacteristic:(CBCharacteristic *)c { later(0.05, ^{ [self->to peripheral:self didUpdateNotificationStateForCharacteristic:c error:nil]; }); }
- (void)writeValue:(NSData *)d forCharacteristic:(CBCharacteristic *)c type:(CBCharacteristicWriteType)t {
    if (![c.UUID isEqual:UU("2")]) return;
    for (NSData *part in [phone reply:d]) later(0.02, ^{ if (self->st != CBPeripheralStateConnected) return; self->rx.value = part; [self->to peripheral:self didUpdateValueForCharacteristic:self->rx error:nil]; });
}
@end
@interface FakeCentral : CBCentralManager { @public __unsafe_unretained id to; } @end
@implementation FakeCentral
- (CBManagerState)state { return CBManagerStatePoweredOn; }
- (void)stopScan {}
- (NSArray *)retrieveConnectedPeripheralsWithServices:(NSArray *)s { return @[]; }
- (void)scanForPeripheralsWithServices:(NSArray *)s options:(NSDictionary *)o {
    double t = 0.1;
    for (Phone *p in phones) {
        if (![p->cfg[@"proto"] hasPrefix:@"jbl"]) continue;
        FakePeripheral *f = make(FakePeripheral.class); f->phone = p; f->uid = NSUUID.UUID; f->rx = nil;
        CBMutableCharacteristic *rx = [[CBMutableCharacteristic alloc] initWithType:UU("1") properties:CBCharacteristicPropertyNotify value:nil permissions:CBAttributePermissionsReadable];
        CBMutableCharacteristic *tx = [[CBMutableCharacteristic alloc] initWithType:UU("2") properties:CBCharacteristicPropertyWriteWithoutResponse value:nil permissions:CBAttributePermissionsWriteable];
        f->svc = [[CBMutableService alloc] initWithType:UU("0") primary:YES]; f->svc.characteristics = @[rx, tx]; f->rx = rx;
        NSMutableDictionary *ad = [@{CBAdvertisementDataLocalNameKey: p->cfg[@"adv"] ?: [p->cfg[@"name"] stringByAppendingString:@"-LE"]} mutableCopy];
        if ([p->cfg[@"proto"] isEqual:@"jbl4"] && p->cfg[@"pid"]) { int pid = [p->cfg[@"pid"] intValue]; ad[CBAdvertisementDataManufacturerDataKey] = B(0xCB, 0x0E, pid & 255, pid >> 8, 0, 0); }
        later(t, ^{ [self->to centralManager:self didDiscoverPeripheral:f advertisementData:ad RSSI:p->cfg[@"rssi"] ?: @(-50)]; }); t += 0.05;
    }
}
- (void)connectPeripheral:(FakePeripheral *)p options:(NSDictionary *)o { later(0.05, ^{ p->st = CBPeripheralStateConnected; }); }
- (void)cancelPeripheralConnection:(FakePeripheral *)p { p->st = CBPeripheralStateDisconnected; p->to = nil; }
@end
static id initCentral(id self, SEL s, id delegate, dispatch_queue_t q) { FakeCentral *c = make(FakeCentral.class); c->to = delegate; [keep addObject:self]; return c; }

__attribute__((constructor)) static void install(void) {
    if (!getenv("SIM")) return;
    keep = [NSMutableArray array]; NSMutableArray *all = [NSMutableArray array];
    for (NSDictionary *d in [NSJSONSerialization JSONObjectWithData:[@(getenv("SIM")) dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil]) { Phone *p = [Phone new]; p->cfg = d; p->state = 'o'; [all addObject:p]; }
    phones = all;
    method_setImplementation(class_getClassMethod(IOBluetoothDevice.class, @selector(pairedDevices)), (IMP)pairedDevices);
    method_setImplementation(class_getInstanceMethod(CBCentralManager.class, @selector(initWithDelegate:queue:)), (IMP)initCentral);
}
