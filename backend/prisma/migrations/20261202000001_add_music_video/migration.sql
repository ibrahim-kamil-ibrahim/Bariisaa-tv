-- AlterTable
ALTER TABLE "music_tracks" ALTER COLUMN "audioUrl" DROP NOT NULL;
ALTER TABLE "music_tracks" ADD COLUMN "videoUrl" TEXT;
ALTER TABLE "music_tracks" ADD COLUMN "mediaType" TEXT NOT NULL DEFAULT 'audio';

