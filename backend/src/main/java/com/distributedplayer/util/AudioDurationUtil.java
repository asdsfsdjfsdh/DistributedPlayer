package com.distributedplayer.util;

import java.io.File;
import java.io.IOException;
import java.io.RandomAccessFile;

/**
 * 音频时长读取工具
 * <p>
 * 支持格式：
 * <ul>
 *   <li>OGG Vorbis（纯音频）</li>
 *   <li>OGG Theora + Vorbis（视频+音轨混合容器）</li>
 *   <li>MP3（MPEG1 Layer3，含 ID3v2 标签跳过）</li>
 * </ul>
 */
public class AudioDurationUtil {

    /** MPEG1 Layer3 每帧采样数 */
    private static final int MPEG1_L3_SAMPLES = 1152;

    /** MPEG1 Layer3 比特率对照表 (kbps) */
    private static final int[] MP3_BITRATES = {
            0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320
    };

    /** MPEG1 采样率对照表 */
    private static final int[] MPEG1_SAMPLERATES = { 44100, 48000, 32000 };

    private AudioDurationUtil() {
    }

    // ==================== OGG ====================

    /**
     * 读取 OGG 文件时长（秒），支持纯 Vorbis 和 Theora+Vorbis 混合容器
     */
    public static int getOggDurationSeconds(File file) throws IOException {
        try (RandomAccessFile raf = new RandomAccessFile(file, "r")) {
            long fileSize = raf.length();
            if (fileSize < 27) {
                return 0;
            }

            int vorbisSerial = -1;
            int sampleRate = -1;
            long lastGranule = -1;

            long offset = 0;
            byte[] headerBuf = new byte[27];

            while (offset + 27 <= fileSize) {
                raf.seek(offset);
                raf.readFully(headerBuf);

                if (headerBuf[0] != 'O' || headerBuf[1] != 'g'
                        || headerBuf[2] != 'g' || headerBuf[3] != 'S') {
                    break;
                }

                int pageSegments = headerBuf[26] & 0xFF;
                int serial = ((headerBuf[14] & 0xFF))
                        | ((headerBuf[15] & 0xFF) << 8)
                        | ((headerBuf[16] & 0xFF) << 16)
                        | ((headerBuf[17] & 0xFF) << 24);

                byte[] segmentTable = new byte[pageSegments];
                raf.readFully(segmentTable);
                int dataSize = 0;
                for (byte b : segmentTable) {
                    dataSize += (b & 0xFF);
                }

                if (vorbisSerial < 0 && dataSize >= 16) {
                    raf.seek(offset + 27 + pageSegments);
                    byte[] head = new byte[16];
                    raf.readFully(head);
                    if (head[0] == 0x01 && head[1] == 'v' && head[2] == 'o'
                            && head[3] == 'r' && head[4] == 'b'
                            && head[5] == 'i' && head[6] == 's') {
                        vorbisSerial = serial;
                        sampleRate = (head[12] & 0xFF)
                                | ((head[13] & 0xFF) << 8)
                                | ((head[14] & 0xFF) << 16)
                                | ((head[15] & 0xFF) << 24);
                    }
                }

                if (serial == vorbisSerial) {
                    long granule = ((long) (headerBuf[6] & 0xFF))
                            | ((long) (headerBuf[7] & 0xFF) << 8)
                            | ((long) (headerBuf[8] & 0xFF) << 16)
                            | ((long) (headerBuf[9] & 0xFF) << 24)
                            | ((long) (headerBuf[10] & 0xFF) << 32)
                            | ((long) (headerBuf[11] & 0xFF) << 40)
                            | ((long) (headerBuf[12] & 0xFF) << 48)
                            | ((long) (headerBuf[13] & 0xFF) << 56);
                    if (granule > 0) {
                        lastGranule = granule;
                    }
                }

                offset += 27 + pageSegments + dataSize;
            }

            if (sampleRate <= 0 || lastGranule <= 0) {
                return 0;
            }
            return (int) (lastGranule / sampleRate);
        }
    }

    // ==================== MP3 ====================

    /**
     * 读取 MP3 文件时长（秒），支持 ID3v2 标签跳过
     */
    public static int getMp3DurationSeconds(File file) throws IOException {
        try (RandomAccessFile raf = new RandomAccessFile(file, "r")) {
            long fileSize = raf.length();
            if (fileSize < 4) {
                return 0;
            }

            long offset = 0;

            byte[] tag = new byte[3];
            raf.readFully(tag);
            if (tag[0] == 'I' && tag[1] == 'D' && tag[2] == '3') {
                raf.skipBytes(3);
                byte[] sizeBytes = new byte[4];
                raf.readFully(sizeBytes);
                int id3v2Size = ((sizeBytes[0] & 0x7F) << 21)
                        | ((sizeBytes[1] & 0x7F) << 14)
                        | ((sizeBytes[2] & 0x7F) << 7)
                        | (sizeBytes[3] & 0x7F);
                offset = 10 + id3v2Size;
            }

            long maxOffset = fileSize - 4;
            for (; offset <= maxOffset; offset++) {
                raf.seek(offset);
                int b1 = raf.read() & 0xFF;
                if (b1 != 0xFF) {
                    continue;
                }
                int b2 = raf.read() & 0xFF;
                if ((b2 & 0xE0) != 0xE0) {
                    continue;
                }
                int b3 = raf.read() & 0xFF;
                int b4 = raf.read() & 0xFF;

                int versionIdx = (b2 >> 3) & 0x03;
                int layerDesc = (b2 >> 1) & 0x03;
                int bitrateIdx = (b3 >> 4) & 0x0F;
                int sampleRateIdx = (b2 >> 2) & 0x03;
                int padding = (b3 >> 1) & 0x01;

                if (versionIdx != 3 || layerDesc != 1) {
                    continue;
                }
                if (bitrateIdx < 1 || bitrateIdx > 14) {
                    continue;
                }

                int bitrate = MP3_BITRATES[bitrateIdx];
                int sampleRate = MPEG1_SAMPLERATES[sampleRateIdx];
                int frameSize = (144 * bitrate * 1000) / sampleRate + padding;

                if (frameSize <= 0) {
                    continue;
                }

                long audioDataSize = fileSize - offset;
                long frameCount = audioDataSize / frameSize;
                return (int) (frameCount * MPEG1_L3_SAMPLES / sampleRate);
            }

            return 0;
        }
    }

    // ==================== 通用入口 ====================

    /**
     * 通用时长读取（根据文件扩展名分发）
     */
    public static int getDurationSeconds(File file) {
        try {
            String name = file.getName().toLowerCase();
            if (name.endsWith(".ogg")) {
                return getOggDurationSeconds(file);
            }
            if (name.endsWith(".mp3")) {
                return getMp3DurationSeconds(file);
            }
            return 0;
        } catch (IOException e) {
            return 0;
        }
    }
}
