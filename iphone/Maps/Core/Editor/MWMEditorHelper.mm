#import "MWMEditorHelper.h"
#import <CoreApi/AppInfo.h>
#import "MWMAuthorizationCommon.h"

#include "editor/osm_auth.hpp"
#include "editor/osm_editor.hpp"

@interface MWMDuplicateReview ()
@property(nonatomic, copy, readwrite) NSString * name;
@property(nonatomic, copy, readwrite) NSString * category;
@property(nonatomic, readwrite) NSUInteger distanceMeters;
@property(nonatomic, strong, readwrite) NSURL * osmURL;
@property(nonatomic, copy) NSString * mapName;
@property(nonatomic) uint32_t featureIndex;
@property(nonatomic, copy) NSString * osmPath;
@end

@implementation MWMDuplicateReview
@end

@implementation MWMEditorHelper

+ (NSArray<MWMDuplicateReview *> *)duplicateReviews
{
  NSMutableArray<MWMDuplicateReview *> * reviews = [NSMutableArray array];
  auto const baseURL = osm::OsmOAuth::ServerAuth().GetBaseUrl();
  for (auto const & item : osm::Editor::Instance().GetDuplicateReviews())
  {
    MWMDuplicateReview * review = [[MWMDuplicateReview alloc] init];
    review.mapName = @(item.m_featureId.m_mwmId.GetInfo()->GetCountryName().c_str());
    review.featureIndex = item.m_featureId.m_index;
    review.osmPath = @(item.m_candidate.m_osmPath.c_str());
    review.name = @(item.m_candidate.m_name.c_str());
    review.category = @(item.m_category.c_str());
    review.distanceMeters = item.m_candidate.m_distanceMeters;
    review.osmURL = [NSURL URLWithString:@((baseURL + item.m_candidate.m_osmPath).c_str())];
    [reviews addObject:review];
  }
  return reviews;
}

+ (BOOL)resolveDuplicateReview:(MWMDuplicateReview *)review createSeparate:(BOOL)createSeparate
{
  if (!osm::Editor::Instance().ResolveDuplicateReview(review.mapName.UTF8String, review.featureIndex,
                                                      review.osmPath.UTF8String, createSeparate))
  {
    return NO;
  }
  if (createSeparate)
    [self uploadEdits:^(UIBackgroundFetchResult result){}];
  return YES;
}

+ (void)uploadEdits:(void (^)(UIBackgroundFetchResult))completionHandler
{
  if (!osm_auth_ios::AuthorizationHaveCredentials() ||
      Platform::EConnectionType::CONNECTION_NONE == Platform::ConnectionStatus())
  {
    completionHandler(UIBackgroundFetchResultFailed);
  }
  else
  {
    auto const lambda = [completionHandler](osm::Editor::UploadResult result)
    {
      switch (result)
      {
      case osm::Editor::UploadResult::Success: completionHandler(UIBackgroundFetchResultNewData); break;
      case osm::Editor::UploadResult::Error: completionHandler(UIBackgroundFetchResultFailed); break;
      case osm::Editor::UploadResult::NothingToUpload: completionHandler(UIBackgroundFetchResultNoData); break;
      }
    };
    std::string const oauthToken = osm_auth_ios::AuthorizationGetCredentials();
    switch (osm::Editor::Instance().UploadChanges(
        oauthToken,
        {{"created_by", std::string("Organic Maps " OMIM_OS_NAME " ") + AppInfo.sharedInfo.bundleVersion.UTF8String},
         {"bundle_id", NSBundle.mainBundle.bundleIdentifier.UTF8String}},
        lambda))
    {
    case osm::Editor::UploadStart::Started: break;
    // Unlike Android, the result does not reschedule anything here: it only ends the background
    // task, so both reasons for not starting are reported the same way.
    case osm::Editor::UploadStart::AlreadyUploading:  // fallthrough
    case osm::Editor::UploadStart::NothingToUpload: completionHandler(UIBackgroundFetchResultNoData); break;
    }
  }
}

@end
