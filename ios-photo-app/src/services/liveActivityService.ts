/**
 * liveActivityService.ts - Dịch vụ điều khiển Live Activity (ActivityKit / Dynamic Island)
 * và Tác vụ chạy nền (Background Mode) trên iOS.
 */

import { registerPlugin, Capacitor } from "@capacitor/core";
import type { CloudFile } from "../types";
import { formatBytes } from "./fileStorage";

export interface LiveActivityPluginInterface {
  startActivity(options: {
    taskId: string;
    fileName: string;
    fileSizeFormatted: string;
    fileCategory?: string;
  }): Promise<{ success: boolean; taskId: string }>;

  updateActivity(options: {
    taskId: string;
    progress: number;
    speed: string;
    downloadedFormatted: string;
    statusMessage?: string;
  }): Promise<{ success: boolean }>;

  pauseActivity(options: {
    taskId: string;
    progress: number;
    downloadedFormatted: string;
  }): Promise<{ success: boolean }>;

  endActivity(options: {
    taskId: string;
    fileName?: string;
    isCompleted: boolean;
    isError?: boolean;
    statusMessage?: string;
  }): Promise<{ success: boolean }>;

  isSupported(): Promise<{ supported: boolean }>;
}

const LiveActivity = registerPlugin<LiveActivityPluginInterface>("LiveActivity");

// Quản lý bộ đệm thời gian cập nhật để tránh gọi Native Bridge quá dồn dập
const lastUpdateMap = new Map<string, number>();

/**
 * Kiểm tra xem Live Activity có được hỗ trợ trên thiết bị hiện tại không (iOS 16.2+)
 */
export async function isLiveActivitySupported(): Promise<boolean> {
  if (!Capacitor.isNativePlatform()) return false;
  try {
    const res = await LiveActivity.isSupported();
    return !!res?.supported;
  } catch {
    return false;
  }
}

/**
 * Kích hoạt Live Activity và Tác vụ chạy nền khi bắt đầu tải file
 */
export async function startDownloadLiveActivity(taskId: string, file: CloudFile): Promise<void> {
  if (!Capacitor.isNativePlatform()) return;

  try {
    lastUpdateMap.set(taskId, Date.now());
    await LiveActivity.startActivity({
      taskId,
      fileName: file.name,
      fileSizeFormatted: file.sizeFormatted,
      fileCategory: file.category || file.extension || "app",
    });
  } catch (err) {
    console.warn("[LiveActivity] Không thể khởi chạy Live Activity:", err);
  }
}

/**
 * Cập nhật tiến trình thời gian thực lên Live Activity trên Màn hình khóa và Dynamic Island
 */
export async function updateDownloadLiveActivity(
  taskId: string,
  percent: number,
  speed?: string,
  currentBytes?: number,
  totalBytes?: number
): Promise<void> {
  if (!Capacitor.isNativePlatform()) return;

  const now = Date.now();
  const last = lastUpdateMap.get(taskId) || 0;
  // Giới hạn tần suất cập nhật tối đa 3 lần/giây để mượt mà và tiết kiệm pin
  if (now - last < 320 && percent < 100) {
    return;
  }
  lastUpdateMap.set(taskId, now);

  const progress = Math.min(1.0, Math.max(0.0, percent / 100));
  let downloadedFormatted = `${percent}%`;
  if (currentBytes !== undefined && totalBytes !== undefined && totalBytes > 0) {
    downloadedFormatted = `${formatBytes(currentBytes)} / ${formatBytes(totalBytes)}`;
  }

  try {
    await LiveActivity.updateActivity({
      taskId,
      progress,
      speed: speed || "Đang tải...",
      downloadedFormatted,
      statusMessage: percent >= 100 ? "Đã tải xong!" : "Đang tải xuống...",
    });
  } catch (err) {
    console.warn("[LiveActivity] Lỗi cập nhật tiến trình:", err);
  }
}

/**
 * Tạm dừng Live Activity
 */
export async function pauseDownloadLiveActivity(
  taskId: string,
  percent: number,
  downloadedFormatted?: string
): Promise<void> {
  if (!Capacitor.isNativePlatform()) return;
  try {
    await LiveActivity.pauseActivity({
      taskId,
      progress: Math.min(1.0, Math.max(0.0, percent / 100)),
      downloadedFormatted: downloadedFormatted || `${percent}%`,
    });
  } catch (err) {
    console.warn("[LiveActivity] Lỗi tạm dừng Live Activity:", err);
  }
}

/**
 * Kết thúc Live Activity khi tệp đã tải xong hoặc gặp lỗi
 */
export async function endDownloadLiveActivity(
  taskId: string,
  file: CloudFile,
  isCompleted: boolean,
  errorMsg?: string
): Promise<void> {
  if (!Capacitor.isNativePlatform()) return;

  lastUpdateMap.delete(taskId);

  try {
    await LiveActivity.endActivity({
      taskId,
      fileName: file.name,
      isCompleted,
      isError: !isCompleted,
      statusMessage: isCompleted ? "Đã lưu vào Cloud app" : errorMsg || "Lỗi tải tệp",
    });
  } catch (err) {
    console.warn("[LiveActivity] Lỗi kết thúc Live Activity:", err);
  }
}
