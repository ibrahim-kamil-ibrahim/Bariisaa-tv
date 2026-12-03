/* eslint-disable @typescript-eslint/no-explicit-any */
import { mockPrisma } from '../../../test/mocks/prisma.mock';

jest.mock('../../config/database', () => ({
  __esModule: true,
  default: mockPrisma,
}));

jest.mock('../media/video.service', () => ({
  getVideoPlaybackUrl: jest.fn(),
}));

import * as videoService from '../media/video.service';
import { getIntroVideo, INTRO_VIDEO_KEY } from './app-config.service';

describe('app-config service', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('returns url null when no intro video is configured', async () => {
    mockPrisma.appSetting.findUnique.mockResolvedValue(null);

    expect(await getIntroVideo()).toEqual({ url: null, source: null, durationSeconds: null });
    expect(mockPrisma.appSetting.findUnique).toHaveBeenCalledWith({ where: { key: INTRO_VIDEO_KEY } });
    expect(videoService.getVideoPlaybackUrl).not.toHaveBeenCalled();
  });

  it('returns url null when the setting is empty (bundled intro)', async () => {
    mockPrisma.appSetting.findUnique.mockResolvedValue({ key: INTRO_VIDEO_KEY, value: '   ' });

    expect(await getIntroVideo()).toEqual({ url: null, source: null, durationSeconds: null });
  });

  it('passes a full http(s) URL straight through', async () => {
    mockPrisma.appSetting.findUnique.mockResolvedValue({
      key: INTRO_VIDEO_KEY,
      value: 'https://cdn.example.com/intro.mp4',
    });

    expect(await getIntroVideo()).toEqual({
      url: 'https://cdn.example.com/intro.mp4',
      source: 'url',
      durationSeconds: null,
    });
    expect(videoService.getVideoPlaybackUrl).not.toHaveBeenCalled();
  });

  it('resolves a media library id to a playback URL', async () => {
    mockPrisma.appSetting.findUnique.mockResolvedValue({ key: INTRO_VIDEO_KEY, value: 'video-9' });
    (videoService.getVideoPlaybackUrl as jest.Mock).mockResolvedValue({
      url: 'https://r2.example/signed/intro.mp4',
      expiresIn: 300,
      thumbnailUrl: null,
      durationSeconds: 12,
    });

    expect(await getIntroVideo()).toEqual({
      url: 'https://r2.example/signed/intro.mp4',
      source: 'media',
      durationSeconds: 12,
    });
    // Anonymous: the splash calls this before login.
    expect(videoService.getVideoPlaybackUrl).toHaveBeenCalledWith('video-9');
  });

  it('falls back to null when playback is not allowed (PREMIUM/missing video)', async () => {
    mockPrisma.appSetting.findUnique.mockResolvedValue({ key: INTRO_VIDEO_KEY, value: 'video-9' });
    (videoService.getVideoPlaybackUrl as jest.Mock).mockRejectedValue(new Error('Login required'));

    expect(await getIntroVideo()).toEqual({ url: null, source: null, durationSeconds: null });
  });

  it('never throws when the settings table is unreachable', async () => {
    mockPrisma.appSetting.findUnique.mockRejectedValue(new Error('db down'));

    expect(await getIntroVideo()).toEqual({ url: null, source: null, durationSeconds: null });
  });
});
