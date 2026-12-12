import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Generative art presets for custom canvas media & reels.
enum GenerativeArtStyle {
  cosmicCrystal,
  cyberRain,
  lavenderWaves,
  amethystPortal,
  neonDunes,
  auroraMesh,
}

enum PostTopic {
  general,
  computerScience,
  researchMethodology,
  aiCreativity,
}

enum PostCategory {
  all,
  general,
  computerScience,
  researchMethod,
  aiArt,
  following,
  favorites,
}

@immutable
class StoryHighlight {
  const StoryHighlight({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.icon,
    required this.gradient,
    this.imageAsset,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final IconData icon;
  final List<Color> gradient;
  final String? imageAsset;
}

@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.displayNameAr,
    required this.displayNameEn,
    required this.bioAr,
    required this.bioEn,
    required this.aiAuraTagAr,
    required this.aiAuraTagEn,
    required this.avatarColors,
    this.avatarAsset,
    this.avatarBytes,
    this.customAvatarStyle,
    this.customAvatarSeed = 42,
    this.isVerified = false,
    this.isAiCreator = false,
    this.isFollowing = false,
    this.isCloseFriend = false,
    this.isLive = false,
    this.hasStory = true,
    this.followersCount = 12400,
    this.followingCount = 412,
    this.postsCount = 36,
    this.noteAr,
    this.noteEn,
    this.highlights = const [],
  });

  final String id;
  final String username;
  final String displayNameAr;
  final String displayNameEn;
  final String bioAr;
  final String bioEn;
  final String aiAuraTagAr;
  final String aiAuraTagEn;
  final List<Color> avatarColors;
  final String? avatarAsset;
  final Uint8List? avatarBytes;
  final GenerativeArtStyle? customAvatarStyle;
  final int customAvatarSeed;
  final bool isVerified;
  final bool isAiCreator;
  final bool isFollowing;
  final bool isCloseFriend;
  final bool isLive;
  final bool hasStory;
  final int followersCount;
  final int followingCount;
  final int postsCount;
  final String? noteAr;
  final String? noteEn;
  final List<StoryHighlight> highlights;

  UserProfile copyWith({
    String? username,
    String? displayNameAr,
    String? displayNameEn,
    String? bioAr,
    String? bioEn,
    String? avatarAsset,
    bool clearAvatarAsset = false,
    Uint8List? avatarBytes,
    bool clearAvatarBytes = false,
    GenerativeArtStyle? customAvatarStyle,
    int? customAvatarSeed,
    List<Color>? avatarColors,
    bool? isFollowing,
    bool? isCloseFriend,
    int? followersCount,
    int? postsCount,
    String? noteAr,
    String? noteEn,
  }) {
    return UserProfile(
      id: id,
      username: username ?? this.username,
      displayNameAr: displayNameAr ?? this.displayNameAr,
      displayNameEn: displayNameEn ?? this.displayNameEn,
      bioAr: bioAr ?? this.bioAr,
      bioEn: bioEn ?? this.bioEn,
      aiAuraTagAr: aiAuraTagAr,
      aiAuraTagEn: aiAuraTagEn,
      avatarColors: avatarColors ?? this.avatarColors,
      avatarAsset: clearAvatarAsset ? null : (avatarAsset ?? this.avatarAsset),
      avatarBytes: clearAvatarBytes ? null : (avatarBytes ?? this.avatarBytes),
      customAvatarStyle: customAvatarStyle ?? this.customAvatarStyle,
      customAvatarSeed: customAvatarSeed ?? this.customAvatarSeed,
      isVerified: isVerified,
      isAiCreator: isAiCreator,
      isFollowing: isFollowing ?? this.isFollowing,
      isCloseFriend: isCloseFriend ?? this.isCloseFriend,
      isLive: isLive,
      hasStory: hasStory,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount,
      postsCount: postsCount ?? this.postsCount,
      noteAr: noteAr ?? this.noteAr,
      noteEn: noteEn ?? this.noteEn,
      highlights: highlights,
    );
  }
}

@immutable
class MediaContent {
  const MediaContent({
    this.assetPath,
    this.memoryBytes,
    this.generativeStyle = GenerativeArtStyle.cosmicCrystal,
    this.palette = const [
      Color(0xFF4C1D95),
      Color(0xFF8B5CF6),
      Color(0xFFE879F9),
    ],
    this.seed = 42,
    this.filterOverlay,
    this.filterIntensity = 0.0,
  });

  final String? assetPath;
  final Uint8List? memoryBytes;
  final GenerativeArtStyle generativeStyle;
  final List<Color> palette;
  final int seed;
  final Color? filterOverlay;
  final double filterIntensity;
}

@immutable
class StoryPoll {
  const StoryPoll({
    required this.questionAr,
    required this.questionEn,
    required this.optionAAr,
    required this.optionAEn,
    required this.optionBAr,
    required this.optionBEn,
    this.votesA = 68,
    this.votesB = 32,
    this.userChoice,
  });

  final String questionAr;
  final String questionEn;
  final String optionAAr;
  final String optionAEn;
  final String optionBAr;
  final String optionBEn;
  final int votesA;
  final int votesB;
  final int? userChoice; // 0 or 1

  StoryPoll copyWith({int? votesA, int? votesB, int? userChoice}) {
    return StoryPoll(
      questionAr: questionAr,
      questionEn: questionEn,
      optionAAr: optionAAr,
      optionAEn: optionAEn,
      optionBAr: optionBAr,
      optionBEn: optionBEn,
      votesA: votesA ?? this.votesA,
      votesB: votesB ?? this.votesB,
      userChoice: userChoice ?? this.userChoice,
    );
  }
}

@immutable
class StorySlide {
  const StorySlide({
    required this.id,
    required this.media,
    required this.captionAr,
    required this.captionEn,
    required this.aiSummaryAr,
    required this.aiSummaryEn,
    required this.timeAgoAr,
    required this.timeAgoEn,
    this.poll,
  });

  final String id;
  final MediaContent media;
  final String captionAr;
  final String captionEn;
  final String aiSummaryAr;
  final String aiSummaryEn;
  final String timeAgoAr;
  final String timeAgoEn;
  final StoryPoll? poll;

  StorySlide copyWith({StoryPoll? poll}) {
    return StorySlide(
      id: id,
      media: media,
      captionAr: captionAr,
      captionEn: captionEn,
      aiSummaryAr: aiSummaryAr,
      aiSummaryEn: aiSummaryEn,
      timeAgoAr: timeAgoAr,
      timeAgoEn: timeAgoEn,
      poll: poll ?? this.poll,
    );
  }
}

@immutable
class StoryCollection {
  const StoryCollection({
    required this.id,
    required this.user,
    required this.slides,
    this.isViewed = false,
  });

  final String id;
  final UserProfile user;
  final List<StorySlide> slides;
  final bool isViewed;

  StoryCollection copyWith({List<StorySlide>? slides, bool? isViewed}) {
    return StoryCollection(
      id: id,
      user: user,
      slides: slides ?? this.slides,
      isViewed: isViewed ?? this.isViewed,
    );
  }
}

@immutable
class CommentItem {
  const CommentItem({
    required this.id,
    required this.authorName,
    required this.authorHandle,
    required this.avatarColors,
    this.avatarAsset,
    required this.text,
    required this.timeAgoAr,
    required this.timeAgoEn,
    this.likesCount = 0,
    this.isLiked = false,
    this.isAiSuggestion = false,
    this.replies = const [],
  });

  final String id;
  final String authorName;
  final String authorHandle;
  final List<Color> avatarColors;
  final String? avatarAsset;
  final String text;
  final String timeAgoAr;
  final String timeAgoEn;
  final int likesCount;
  final bool isLiked;
  final bool isAiSuggestion;
  final List<CommentItem> replies;

  CommentItem copyWith({bool? isLiked, int? likesCount}) {
    return CommentItem(
      id: id,
      authorName: authorName,
      authorHandle: authorHandle,
      avatarColors: avatarColors,
      avatarAsset: avatarAsset,
      text: text,
      timeAgoAr: timeAgoAr,
      timeAgoEn: timeAgoEn,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
      isAiSuggestion: isAiSuggestion,
      replies: replies,
    );
  }
}

@immutable
class PostItem {
  const PostItem({
    required this.id,
    required this.author,
    required this.mediaItems,
    required this.captionAr,
    required this.captionEn,
    required this.locationAr,
    required this.locationEn,
    required this.timeAgoAr,
    required this.timeAgoEn,
    required this.aiModel,
    required this.aiPrompt,
    required this.aiAltTextAr,
    required this.aiAltTextEn,
    required this.aiMoodTagsAr,
    required this.aiMoodTagsEn,
    required this.aiPalette,
    required this.hashtags,
    this.topic = PostTopic.general,
    this.aspectRatio = 1.0,
    this.likesCount = 240,
    this.isLiked = false,
    this.isBookmarked = false,
    this.isFavorite = false,
    this.isAiGenerated = false,
    this.isReel = false,
    this.savedCollection = 'إلهام بنفسجي',
    this.comments = const [],
    this.likedBySample = const ['نور', 'ليلى', 'كريم'],
    this.viewCount = 18400,
  });

  final String id;
  final UserProfile author;
  final List<MediaContent> mediaItems;
  final String captionAr;
  final String captionEn;
  final String locationAr;
  final String locationEn;
  final String timeAgoAr;
  final String timeAgoEn;
  final String aiModel;
  final String aiPrompt;
  final String aiAltTextAr;
  final String aiAltTextEn;
  final List<String> aiMoodTagsAr;
  final List<String> aiMoodTagsEn;
  final List<Color> aiPalette;
  final List<String> hashtags;
  final PostTopic topic;
  final double aspectRatio;
  final int likesCount;
  final bool isLiked;
  final bool isBookmarked;
  final bool isFavorite;
  final bool isAiGenerated;
  final bool isReel;
  final String savedCollection;
  final List<CommentItem> comments;
  final List<String> likedBySample;
  final int viewCount;

  PostItem copyWith({
    UserProfile? author,
    int? likesCount,
    bool? isLiked,
    bool? isBookmarked,
    bool? isFavorite,
    String? savedCollection,
    List<CommentItem>? comments,
  }) {
    return PostItem(
      id: id,
      author: author ?? this.author,
      mediaItems: mediaItems,
      captionAr: captionAr,
      captionEn: captionEn,
      locationAr: locationAr,
      locationEn: locationEn,
      timeAgoAr: timeAgoAr,
      timeAgoEn: timeAgoEn,
      aiModel: aiModel,
      aiPrompt: aiPrompt,
      aiAltTextAr: aiAltTextAr,
      aiAltTextEn: aiAltTextEn,
      aiMoodTagsAr: aiMoodTagsAr,
      aiMoodTagsEn: aiMoodTagsEn,
      aiPalette: aiPalette,
      hashtags: hashtags,
      topic: topic,
      aspectRatio: aspectRatio,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      isFavorite: isFavorite ?? this.isFavorite,
      isAiGenerated: isAiGenerated,
      isReel: isReel,
      savedCollection: savedCollection ?? this.savedCollection,
      comments: comments ?? this.comments,
      likedBySample: likedBySample,
      viewCount: viewCount,
    );
  }
}

@immutable
class ReelItem {
  const ReelItem({
    required this.id,
    required this.author,
    required this.titleAr,
    required this.titleEn,
    required this.captionAr,
    required this.captionEn,
    required this.audioTitle,
    required this.aiCaptionsAr,
    required this.aiCaptionsEn,
    required this.aiChaptersAr,
    required this.aiChaptersEn,
    required this.media,
    this.likesCount = 4200,
    this.commentsCount = 190,
    this.sharesCount = 310,
    this.viewsCount = 92400,
    this.isLiked = false,
    this.isSaved = false,
  });

  final String id;
  final UserProfile author;
  final String titleAr;
  final String titleEn;
  final String captionAr;
  final String captionEn;
  final String audioTitle;
  final List<String> aiCaptionsAr;
  final List<String> aiCaptionsEn;
  final List<String> aiChaptersAr;
  final List<String> aiChaptersEn;
  final MediaContent media;
  final int likesCount;
  final int commentsCount;
  final int sharesCount;
  final int viewsCount;
  final bool isLiked;
  final bool isSaved;

  ReelItem copyWith({
    bool? isLiked,
    bool? isSaved,
    int? likesCount,
    int? commentsCount,
  }) {
    return ReelItem(
      id: id,
      author: author,
      titleAr: titleAr,
      titleEn: titleEn,
      captionAr: captionAr,
      captionEn: captionEn,
      audioTitle: audioTitle,
      aiCaptionsAr: aiCaptionsAr,
      aiCaptionsEn: aiCaptionsEn,
      aiChaptersAr: aiChaptersAr,
      aiChaptersEn: aiChaptersEn,
      media: media,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      sharesCount: sharesCount,
      viewsCount: viewsCount,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
    );
  }
}

enum ActivityGroup { today, thisWeek, suggestions }

enum ActivityType { like, comment, follow, followRequest, aiDigest, mention }

@immutable
class ActivityNotification {
  const ActivityNotification({
    required this.id,
    required this.user,
    required this.group,
    required this.type,
    required this.messageAr,
    required this.messageEn,
    required this.timeAgoAr,
    required this.timeAgoEn,
    this.thumbnailAsset,
    this.isUnread = false,
    this.isAccepted = false,
  });

  final String id;
  final UserProfile user;
  final ActivityGroup group;
  final ActivityType type;
  final String messageAr;
  final String messageEn;
  final String timeAgoAr;
  final String timeAgoEn;
  final String? thumbnailAsset;
  final bool isUnread;
  final bool isAccepted;

  ActivityNotification copyWith({bool? isUnread, bool? isAccepted}) {
    return ActivityNotification(
      id: id,
      user: user,
      group: group,
      type: type,
      messageAr: messageAr,
      messageEn: messageEn,
      timeAgoAr: timeAgoAr,
      timeAgoEn: timeAgoEn,
      thumbnailAsset: thumbnailAsset,
      isUnread: isUnread ?? this.isUnread,
      isAccepted: isAccepted ?? this.isAccepted,
    );
  }
}

@immutable
class DirectMessage {
  const DirectMessage({
    required this.id,
    required this.isFromMe,
    required this.text,
    required this.timeLabel,
    this.reaction,
    this.isVoiceNote = false,
    this.voiceDuration = '0:18',
    this.voiceAudioPath,
    this.waveformBars = const [],
    this.sharedPostTitle,
    this.sharedPostAsset,
  });

  final String id;
  final bool isFromMe;
  final String text;
  final String timeLabel;
  final String? reaction;
  final bool isVoiceNote;
  final String voiceDuration;
  final String? voiceAudioPath;
  final List<double> waveformBars;
  final String? sharedPostTitle;
  final String? sharedPostAsset;

  DirectMessage copyWith({String? reaction}) {
    return DirectMessage(
      id: id,
      isFromMe: isFromMe,
      text: text,
      timeLabel: timeLabel,
      reaction: reaction ?? this.reaction,
      isVoiceNote: isVoiceNote,
      voiceDuration: voiceDuration,
      voiceAudioPath: voiceAudioPath,
      waveformBars: waveformBars,
      sharedPostTitle: sharedPostTitle,
      sharedPostAsset: sharedPostAsset,
    );
  }
}

@immutable
class DirectThread {
  const DirectThread({
    required this.id,
    required this.peer,
    required this.messages,
    this.unreadCount = 0,
    this.isPinnedAi = false,
    this.isOnline = true,
  });

  final String id;
  final UserProfile peer;
  final List<DirectMessage> messages;
  final int unreadCount;
  final bool isPinnedAi;
  final bool isOnline;

  DirectThread copyWith({
    List<DirectMessage>? messages,
    int? unreadCount,
  }) {
    return DirectThread(
      id: id,
      peer: peer,
      messages: messages ?? this.messages,
      unreadCount: unreadCount ?? this.unreadCount,
      isPinnedAi: isPinnedAi,
      isOnline: isOnline,
    );
  }
}

