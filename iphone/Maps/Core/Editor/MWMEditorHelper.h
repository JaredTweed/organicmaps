NS_ASSUME_NONNULL_BEGIN

@interface MWMDuplicateReview : NSObject
@property(nonatomic, readonly) NSString * name;
@property(nonatomic, readonly) NSString * category;
@property(nonatomic, readonly) NSUInteger distanceMeters;
@property(nonatomic, readonly) NSURL * osmURL;
@end

@interface MWMEditorHelper : NSObject

+ (void)uploadEdits:(void (^)(UIBackgroundFetchResult))completionHandler;
+ (NSArray<MWMDuplicateReview *> *)duplicateReviews;
+ (BOOL)resolveDuplicateReview:(MWMDuplicateReview *)review
                createSeparate:(BOOL)createSeparate NS_SWIFT_NAME(resolveDuplicateReview(_:createSeparate:));

@end

NS_ASSUME_NONNULL_END
