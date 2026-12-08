/**
 * shareService.ts - Dịch vụ chia sẻ & Cài đặt Sideload đa ứng dụng (TrollStore, ESign, Scarlet, Feather, AltStore, SideStore...)
 * Hỗ trợ xuất tệp nhị phân trực tiếp ra iOS Native Filesystem và mở UIActivityViewController chuẩn với đầy đủ quyền Document Handler.
 */

import { Capacitor } from "@capacitor/core";
import { Filesystem, Directory } from "@capacitor/filesystem";
import { Share } from "@capacitor/share";
import type { CloudFile, TelegramConfig } from "../types";
import { getCachedFileData } from "./fileStorage";
import { downloadTelegramFile } from "./telegramDriveService";
import { presentNativeShareSheet } from "./nativeBridge";

/**
 * Chuyển đổi an toàn ArrayBuffer sang chuỗi Base64 theo từng khối nhỏ (tránh tràn Stack Call trong JS engine)
 */
export function arrayBufferToBase64(buffer: ArrayBuffer): string {
  let binary = "";
  const bytes = new Uint8Array(buffer);
  const len = bytes.byteLength;
  const chunkSize = 0x8000; // Khối 32 KB
  for (let i = 0; i < len; i += chunkSize) {
    binary += String.fromCharCode.apply(
      null,
      bytes.subarray(i, Math.min(i + chunkSize, len)) as any
    );
  }
  return btoa(binary);
}

/**
 * Ghi bộ đệm dữ liệu vào hệ thống tệp cục bộ iOS (Directory.Cache) theo từng khối (Chunking)
 * Đảm bảo các tệp lớn (80MB - 1GB+) được ghi mượt mà, không giật lag và không bị giới hạn bộ nhớ IPC.
 */
export async function writeBufferToNativeCache(
  fileName: string,
  buffer: ArrayBuffer,
  onProgress?: (percent: number) => void
): Promise<string> {
  const CHUNK_SIZE = 5 * 1024 * 1024; // 5 MB mỗi khối truyền qua Bridge
  const totalChunks = Math.ceil(buffer.byteLength / CHUNK_SIZE);

  if (totalChunks <= 1) {
    const base64Data = arrayBufferToBase64(buffer);
    await Filesystem.writeFile({
      path: fileName,
      data: base64Data,
      directory: Directory.Cache,
      recursive: true,
    });
    onProgress?.(100);
  } else {
    for (let i = 0; i < totalChunks; i++) {
      const start = i * CHUNK_SIZE;
      const end = Math.min(start + CHUNK_SIZE, buffer.byteLength);
      const slice = buffer.slice(start, end);
      const chunkBase64 = arrayBufferToBase64(slice);

      if (i === 0) {
        await Filesystem.writeFile({
          path: fileName,
          data: chunkBase64,
          directory: Directory.Cache,
          recursive: true,
        });
      } else {
        await Filesystem.appendFile({
          path: fileName,
          data: chunkBase64,
          directory: Directory.Cache,
        });
      }

      const percent = Math.round(((i + 1) / totalChunks) * 100);
      onProgress?.(percent);
    }
  }

  // Lấy đường dẫn file:// tuyệt đối trên iOS
  const res = await Filesystem.getUri({
    path: fileName,
    directory: Directory.Cache,
  });

  return res.uri;
}

/**
 * Mở Native iOS Share Sheet (UIActivityViewController) với đường dẫn file:// thực tế trên đĩa.
 * Nhờ việc truyền file:// với đuôi .ipa trên hệ điều hành, iOS sẽ tự động kích hoạt
 * toàn bộ các ứng dụng Sideload / Ký chứng chỉ đã cài trên thiết bị:
 * TrollStore, ESign, Scarlet, Feather, AltStore, SideStore, GBox, cũng như AirDrop và Lưu vào Tệp.
 */
export async function shareFileWithNativeSheet(
  file: CloudFile,
  dataBuffer: ArrayBuffer,
  onStatusUpdate?: (status: string) => void
): Promise<void> {
  const isNative = Capacitor.isNativePlatform();

  if (isNative) {
    onStatusUpdate?.("Đang chuẩn bị tệp tin cho hệ thống...");
    const nativeUri = await writeBufferToNativeCache(
      file.name,
      dataBuffer,
      (percent) => {
        onStatusUpdate?.(`Đang xuất tệp sang hệ thống (${percent}%)...`);
      }
    );

    const isIpa = isSideloadableFile(file);

    // Ưu tiên trình chia sẻ native hiển thị trên giao diện SwiftUI (Liquid Glass)
    const presented = await presentNativeShareSheet(nativeUri, file.name);
    if (presented) return;

    await Share.share({
      title: file.name,
      text: isIpa
        ? `Cài đặt IPA: ${file.name}`
        : `Chia sẻ tệp: ${file.name}`,
      files: [nativeUri],
      dialogTitle: isIpa
        ? `Cài đặt ${file.name} qua Sideload (TrollStore, ESign, Scarlet...)`
        : `Mở ${file.name} trong ứng dụng`,
    });
  } else {
    // Trình duyệt Web fallback
    const mime = file.mimeType || "application/octet-stream";
    const blob = new Blob([dataBuffer], { type: mime });
    const fileObj = new File([blob], file.name, { type: mime });

    if (navigator.canShare && navigator.canShare({ files: [fileObj] })) {
      await navigator.share({
        files: [fileObj],
        title: file.name,
      });
      return;
    }

    // Tải xuống bình thường trên trình duyệt máy tính
    const a = document.createElement("a");
    a.href = URL.createObjectURL(blob);
    a.download = file.name;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
  }
}

/**
 * Chia sẻ hoặc cài đặt Sideload cho một tệp tin CloudFile bất kỳ
 * Tự động kiểm tra bộ nhớ đệm (Offline Cache), nếu chưa có sẽ tự động tải trước từ Telegram
 */
export async function shareOrSideloadCloudFile(
  config: TelegramConfig,
  file: CloudFile,
  onStatusUpdate?: (status: string) => void
): Promise<void> {
  let dataBuffer: ArrayBuffer | null = await getCachedFileData(file.messageId);

  if (!dataBuffer || dataBuffer.byteLength === 0) {
    onStatusUpdate?.(`Đang tải "${file.name}" từ Telegram...`);
    const res = await downloadTelegramFile(config, file.messageId);
    if (!res || !res.blob) {
      throw new Error("Không thể tải nội dung tệp từ Telegram");
    }
    dataBuffer = await res.blob.arrayBuffer();
  }

  await shareFileWithNativeSheet(file, dataBuffer, onStatusUpdate);
}

/**
 * Kiểm tra xem tệp có phải là định dạng ứng dụng có thể cài đặt thông qua Sideload / Ký chứng chỉ không
 */
export function isSideloadableFile(file: CloudFile): boolean {
  const ext = (file.extension || "").toLowerCase().trim();
  return (
    ["ipa", "tipa", "deb", "dylib", "mobileprovision", "p12"].includes(ext) ||
    file.category === "app"
  );
}
