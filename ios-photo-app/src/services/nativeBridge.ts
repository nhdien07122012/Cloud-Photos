/**
 * nativeBridge.ts - Cầu nối giữa Engine JS (headless) và giao diện SwiftUI Liquid Glass native.
 * Khi chạy trên iOS native, toàn bộ giao diện hiển thị do SwiftUI đảm nhiệm; JS chỉ xử lý
 * MTProto, tải/lên tệp, IndexedDB cache và đẩy trạng thái sang Swift.
 */

import { registerPlugin, Capacitor } from "@capacitor/core";

export interface NativeBridgePluginInterface {
  engineReady(): Promise<{ success: boolean }>;
  syncState(options: { json: string }): Promise<void>;
  cacheThumbnail(options: { messageId: number; base64: string }): Promise<void>;
  presentShareSheet(options: { fileUri: string; title?: string }): Promise<{ success: boolean }>;
  previewReady(options: { messageId: number; fileUri: string }): Promise<void>;
  showToast(options: { message: string; icon?: string }): Promise<void>;
  copyToClipboard(options: { text: string }): Promise<void>;
  exportBackupFile(options: { fileName: string; json: string }): Promise<{ success: boolean }>;
}

const NativeBridge = registerPlugin<NativeBridgePluginInterface>("NativeBridge");

export function isNativeIOS(): boolean {
  return Capacitor.isNativePlatform() && Capacitor.getPlatform() === "ios";
}

/** Loại bỏ toàn bộ emoji khỏi chuỗi hiển thị trên giao diện native. */
export function stripEmojis(text: string): string {
  return (text || "")
    .replace(/[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{200D}\u{2190}-\u{21FF}\u{2300}-\u{23FF}]/gu, "")
    .replace(/\s{2,}/g, " ")
    .trim();
}

function pickToastIcon(message: string): string {
  const m = message.toLowerCase();
  if (m.includes("lỗi") || m.includes("không thể")) return "exclamationmark.triangle.fill";
  if (m.includes("thành công") || m.includes("đã lưu") || m.includes("đã tải lên") || m.includes("đã xóa") || m.includes("đã đồng bộ")) {
    return "checkmark.circle.fill";
  }
  if (m.includes("tạm dừng")) return "pause.circle.fill";
  if (m.includes("đang")) return "arrow.triangle.2.circlepath";
  return "info.circle.fill";
}

export async function notifyEngineReady(): Promise<void> {
  if (!isNativeIOS()) return;
  try {
    await NativeBridge.engineReady();
  } catch (err) {
    console.warn("[NativeBridge] engineReady lỗi:", err);
  }
}

export async function syncStateToNative(payload: unknown): Promise<void> {
  if (!isNativeIOS()) return;
  try {
    await NativeBridge.syncState({ json: JSON.stringify(payload) });
  } catch (err) {
    console.warn("[NativeBridge] syncState lỗi:", err);
  }
}

export async function cacheThumbnailToNative(messageId: number, base64: string): Promise<void> {
  if (!isNativeIOS()) return;
  try {
    await NativeBridge.cacheThumbnail({ messageId, base64 });
  } catch (err) {
    console.warn("[NativeBridge] cacheThumbnail lỗi:", err);
  }
}

export async function presentNativeShareSheet(fileUri: string, title?: string): Promise<boolean> {
  if (!isNativeIOS()) return false;
  try {
    const res = await NativeBridge.presentShareSheet({ fileUri, title });
    return !!res?.success;
  } catch (err) {
    console.warn("[NativeBridge] presentShareSheet lỗi:", err);
    return false;
  }
}

export async function notifyPreviewReady(messageId: number, fileUri: string): Promise<void> {
  if (!isNativeIOS()) return;
  try {
    await NativeBridge.previewReady({ messageId, fileUri });
  } catch (err) {
    console.warn("[NativeBridge] previewReady lỗi:", err);
  }
}

export async function showNativeToast(message: string): Promise<void> {
  if (!isNativeIOS()) return;
  const clean = stripEmojis(message);
  if (!clean) return;
  try {
    await NativeBridge.showToast({ message: clean, icon: pickToastIcon(clean) });
  } catch {
    // bỏ qua
  }
}

export async function exportBackupViaNative(fileName: string, json: string): Promise<boolean> {
  if (!isNativeIOS()) return false;
  try {
    const res = await NativeBridge.exportBackupFile({ fileName, json });
    return !!res?.success;
  } catch (err) {
    console.warn("[NativeBridge] exportBackupFile lỗi:", err);
    return false;
  }
}

export async function copyViaNative(text: string): Promise<boolean> {
  if (!isNativeIOS()) return false;
  try {
    await NativeBridge.copyToClipboard({ text });
    return true;
  } catch {
    return false;
  }
}
