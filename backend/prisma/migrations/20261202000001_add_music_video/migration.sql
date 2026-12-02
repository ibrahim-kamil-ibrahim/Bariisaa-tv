-- AlterTable
ALTER TABLE "MusicTrack" ALTER COLUMN "audioUrl" DROP NOT NULL;
ALTER TABLE "MusicTrack" ADD COLUMN "videoUrl" TEXT;
ALTER TABLE "MusicTrack" ADD COLUMN "mediaType" TEXT NOT NULL DEFAULT 'audio';

