import prisma from '../../config/database';
import * as videoService from '../media/video.service';

/** Setting key written by the admin Settings page ("Intro Video" card). */
export const INTRO_VIDEO_KEY = 'intro_video_id';

export interface IntroVideoConfig {
  /** Signed/direct URL the app should play, or null → use bundled fallback. */
  url: string | null;
  /** How the URL was resolved: a raw URL setting or a Media library video. */
  source: 'url' | 'media' | null;
  durationSeconds: number | null;
}

/**
 * Public app configuration consumed by the mobile splash BEFORE login, so it
 * must never require a session.
 *
 * `intro_video_id` accepts either a full http(s) URL or a Media library id
 * uploaded from the admin panel. Media ids are resolved to a short-lived
 * playback URL here (same path the player uses), which means:
 *   - only PUBLIC videos resolve for anonymous callers (PREMIUM/missing/deleted
 *     simply yield `url: null` and the app falls back to its bundled intro);
 *   - signed R2 URLs are always minted fresh, never stored and never expired
 *     in the database.
 */
export async function getIntroVideo(): Promise<IntroVideoConfig> {
  const empty: IntroVideoConfig = { url: null, source: null, durationSeconds: null };
  try {
    const setting = await prisma.appSetting.findUnique({ where: { key: INTRO_VIDEO_KEY } });
    const raw = setting?.value?.trim();
    if (!raw) return empty;

    if (/^https?:\/\//i.test(raw)) {
      return { url: raw, source: 'url', durationSeconds: null };
    }

    const playback = await videoService.getVideoPlaybackUrl(raw);
    return {
      url: playback.url,
      source: 'media',
      durationSeconds: playback.durationSeconds ?? null,
    };
  } catch {
    // Video not ready, not PUBLIC, or storage unreachable: the client keeps
    // working with the intro bundled in the APK.
    return empty;
  }
}
