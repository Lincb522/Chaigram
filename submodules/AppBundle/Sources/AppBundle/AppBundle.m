#import <AppBundle/AppBundle.h>

NSBundle * _Nonnull getAppBundle() {
    static NSBundle *appBundle = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSBundle *bundle = [NSBundle mainBundle];
        if ([[bundle.bundleURL pathExtension] isEqualToString:@"appex"]) {
            bundle = [NSBundle bundleWithURL:[[bundle.bundleURL URLByDeletingLastPathComponent] URLByDeletingLastPathComponent]];
        } else if ([[bundle.bundleURL pathExtension] isEqualToString:@"framework"]) {
            bundle = [NSBundle bundleWithURL:[[bundle.bundleURL URLByDeletingLastPathComponent] URLByDeletingLastPathComponent]];
        } else if ([[bundle.bundleURL pathExtension] isEqualToString:@"Frameworks"]) {
            bundle = [NSBundle bundleWithURL:[bundle.bundleURL URLByDeletingLastPathComponent]];
        }
        appBundle = bundle;
    });
    
    return appBundle;
}

// Chaigram: read the original alpha-mask pack from the host app, including when called in an extension.
static NSDictionary *ChaigramReadIconDictionary(NSString *name) {
    NSURL *url = [getAppBundle() URLForResource:name withExtension:@"json"];
    NSData *data = url ? [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:NULL] : nil;
    if (!data.length) return nil;
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    return [json isKindOfClass:[NSDictionary class]] ? json : nil;
}

static UIImage *ChaigramTemplateImage(NSString *name, UIImage *fallback) {
    if (!fallback || fallback.size.width <= 0 || fallback.size.height <= 0) return fallback;
    static NSDictionary *mapping;
    static dispatch_once_t mappingOnce;
    dispatch_once(&mappingOnce, ^{
        mapping = ChaigramReadIconDictionary(@"ChaiIconMap");
    });
    NSString *symbol = mapping[name];
    if (![symbol isKindOfClass:[NSString class]]) return fallback;

    static NSDictionary *icons;
    static NSCache *cache;
    static dispatch_once_t iconsOnce;
    dispatch_once(&iconsOnce, ^{
        NSDictionary *pack = ChaigramReadIconDictionary(@"ChaiDefaultIcons");
        if ([pack[@"rendering"] isEqual:@"template"] && [pack[@"icons"] isKindOfClass:[NSDictionary class]]) {
            icons = pack[@"icons"];
        }
        cache = [[NSCache alloc] init];
        cache.totalCostLimit = 8 * 1024 * 1024;
    });
    NSDictionary *entry = icons[symbol];
    if (![entry isKindOfClass:[NSDictionary class]] || ![entry[@"png"] isKindOfClass:[NSString class]]) return fallback;
    CGSize size = fallback.size;
    NSString *key = [NSString stringWithFormat:@"%@/%@/%g", name, NSStringFromCGSize(size), fallback.scale];
    UIImage *result = [cache objectForKey:key];
    if (result) return result;
    NSData *source = [[NSData alloc] initWithBase64EncodedString:entry[@"png"] options:0];
    UIImage *glyph = source.length ? [UIImage imageWithData:source] : nil;
    if (!glyph.CGImage || glyph.size.width != glyph.size.height) return fallback;

    // Retain the exact upstream point box and let Telegram tint the mask for each theme.
    CGFloat side = MIN(size.width, size.height);
    if (size.width == size.height) {
        result = [UIImage imageWithCGImage:glyph.CGImage scale:glyph.size.width / side orientation:UIImageOrientationUp];
    } else {
        UIGraphicsImageRendererFormat *format = [[UIGraphicsImageRendererFormat alloc] init];
        format.opaque = NO;
        format.scale = fallback.scale;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
        result = [renderer imageWithActions:^(__unused UIGraphicsImageRendererContext *context) {
            [glyph drawInRect:CGRectMake((size.width - side) / 2.0, (size.height - side) / 2.0, side, side)];
        }];
    }
    if (!result.CGImage || fabs(result.size.width - size.width) > 0.001 || fabs(result.size.height - size.height) > 0.001) return fallback;
    result = [result imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    if (fallback.flipsForRightToLeftLayoutDirection) result = [result imageFlippedForRightToLeftLayoutDirection];
    if ([name hasPrefix:@"Chat List/Tabs/"]) result.accessibilityIdentifier = [@"chaigram.tab." stringByAppendingString:symbol];
    [cache setObject:result forKey:key cost:CGImageGetBytesPerRow(result.CGImage) * CGImageGetHeight(result.CGImage)];
    return result;
}

@implementation UIImage (AppBundle)

- (instancetype _Nullable)initWithBundleImageName:(NSString * _Nonnull)bundleImageName {
    UIImage *fallback = [UIImage imageNamed:bundleImageName inBundle:getAppBundle() compatibleWithTraitCollection:nil];
    return ChaigramTemplateImage(bundleImageName, fallback);
}

@end
