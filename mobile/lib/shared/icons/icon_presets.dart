/// Every icon gets one of these lightweight presets. The map is name-based so
/// existing screens do not need to know anything about animation.
enum IconAnimationPreset {
  squish,
  pop,
  spin,
  bellRing,
  lockShake,
  shine,
  drawCheck,
  playPulse,
  pauseSquash,
  nudgeLeft,
  nudgeRight,
  nudgeUp,
  nudgeDown,
  rotateCw,
  rotateCcw,
  wiggle,
  blink,
  bounce,
  tilt,
  flash,
  wave,
  hearts,
  starTwinkle,
  bookmarkDrop,
  giftHop,
  settingsSpin,
  tuneSlide,
  gridPop,
  fullscreenOut,
  loginSlide,
  mailHop,
  phoneRing,
  devicesHop,
  globeSpin,
  tagSwing,
  walletTilt,
  pencilWrite,
  textSwap,
  pinDots,
  eyeBlink,
  volumeWave,
  moreDots,
  helpWobble,
  infoPulse,
  shareNodes,
  searchWiggle,
  layerSplit,
}

IconAnimationPreset presetFor(String name) {
  if (name.startsWith('favorite') || name.contains('heart')) {
    return IconAnimationPreset.hearts;
  }
  if (name.startsWith('star')) return IconAnimationPreset.starTwinkle;
  if (name.startsWith('bookmark')) return IconAnimationPreset.bookmarkDrop;
  if (name.startsWith('notifications')) return IconAnimationPreset.bellRing;
  if (name.startsWith('lock')) return IconAnimationPreset.lockShake;
  if (name.startsWith('shield') ||
      name.startsWith('verified') ||
      name.startsWith('badge') ||
      name.startsWith('workspace_premium') ||
      name.startsWith('diamond')) {
    return IconAnimationPreset.shine;
  }
  if (name.contains('check') ||
      name.startsWith('task_alt') ||
      name == 'done_all' ||
      name.startsWith('download_done')) {
    return IconAnimationPreset.drawCheck;
  }
  if (name.startsWith('play')) return IconAnimationPreset.playPulse;
  if (name.startsWith('pause')) return IconAnimationPreset.pauseSquash;
  if (name.startsWith('skip_next') ||
      name.startsWith('arrow_forward') ||
      name.startsWith('chevron_right')) {
    return IconAnimationPreset.nudgeRight;
  }
  if (name.startsWith('skip_previous') ||
      name.startsWith('arrow_back') ||
      name.startsWith('login') ||
      name.startsWith('logout')) {
    return IconAnimationPreset.nudgeLeft;
  }
  if (name.startsWith('arrow_downward') || name.startsWith('download')) {
    return IconAnimationPreset.nudgeDown;
  }
  if (name.startsWith('arrow_forward_ios') ||
      name == 'expand_more_rounded' ||
      name.startsWith('keyboard_arrow_down')) {
    return IconAnimationPreset.nudgeDown;
  }
  if (name.startsWith('forward_10') || name.startsWith('forward_30')) {
    return IconAnimationPreset.rotateCw;
  }
  if (name.startsWith('replay') || name.startsWith('history') ||
      name.startsWith('restore')) {
    return IconAnimationPreset.rotateCcw;
  }
  if (name.startsWith('refresh')) return IconAnimationPreset.rotateCw;
  if (name.startsWith('remove_red_eye') ||
      name.startsWith('visibility')) {
    return IconAnimationPreset.eyeBlink;
  }
  if (name.startsWith('visibility_off')) return IconAnimationPreset.eyeBlink;
  if (name.startsWith('settings')) return IconAnimationPreset.settingsSpin;
  if (name.startsWith('tune')) return IconAnimationPreset.tuneSlide;
  if (name.startsWith('grid_view')) return IconAnimationPreset.gridPop;
  if (name.startsWith('fullscreen')) {
    return IconAnimationPreset.fullscreenOut;
  }
  if (name.startsWith('mail') ||
      name.startsWith('sms') ||
      name.startsWith('chat') ||
      name.startsWith('alternate_email')) {
    return IconAnimationPreset.mailHop;
  }
  if (name.startsWith('phone')) return IconAnimationPreset.phoneRing;
  if (name.startsWith('devices')) return IconAnimationPreset.devicesHop;
  if (name.startsWith('language') || name.startsWith('explore')) {
    return IconAnimationPreset.globeSpin;
  }
  if (name.startsWith('local_offer')) return IconAnimationPreset.tagSwing;
  if (name.startsWith('receipt') ||
      name.startsWith('account_balance_wallet')) {
    return IconAnimationPreset.walletTilt;
  }
  if (name.startsWith('edit') || name.startsWith('camera')) {
    return IconAnimationPreset.pencilWrite;
  }
  if (name.startsWith('text_fields')) return IconAnimationPreset.textSwap;
  if (name.startsWith('pin') || name.startsWith('password')) {
    return IconAnimationPreset.pinDots;
  }
  if (name.startsWith('volume')) return IconAnimationPreset.volumeWave;
  if (name.startsWith('more_horiz')) return IconAnimationPreset.moreDots;
  if (name.startsWith('help')) return IconAnimationPreset.helpWobble;
  if (name.startsWith('info')) return IconAnimationPreset.infoPulse;
  if (name.startsWith('error') ||
      name.startsWith('cloud_off') ||
      name.startsWith('wifi_off')) {
    return IconAnimationPreset.wiggle;
  }
  if (name.startsWith('share') || name.startsWith('send')) {
    return IconAnimationPreset.shareNodes;
  }
  if (name.startsWith('search')) return IconAnimationPreset.searchWiggle;
  if (name.startsWith('redeem')) return IconAnimationPreset.giftHop;
  if (name.startsWith('person') ||
      name.startsWith('face') ||
      name.startsWith('badge')) {
    return IconAnimationPreset.tilt;
  }
  if (name.startsWith('home') || name.startsWith('folder_open')) {
    return IconAnimationPreset.bounce;
  }
  if (name.startsWith('book') ||
      name.startsWith('menu_book') ||
      name.startsWith('auto_stories')) {
    return IconAnimationPreset.bounce;
  }
  if (name.startsWith('music_note')) return IconAnimationPreset.bounce;
  if (name.startsWith('headphones')) return IconAnimationPreset.wave;
  if (name.startsWith('graphic_eq') || name.startsWith('speed')) {
    return IconAnimationPreset.wave;
  }
  if (name.startsWith('bedtime')) return IconAnimationPreset.tilt;
  if (name.startsWith('add') || name.startsWith('close')) {
    return IconAnimationPreset.pop;
  }
  if (name.startsWith('delete')) return IconAnimationPreset.wiggle;
  if (name.startsWith('done_all')) return IconAnimationPreset.drawCheck;
  if (name.startsWith('devices')) return IconAnimationPreset.devicesHop;
  if (name.startsWith('notification')) return IconAnimationPreset.bellRing;
  return IconAnimationPreset.squish;
}
