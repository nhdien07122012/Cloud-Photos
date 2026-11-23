/**
 * FileViewer.tsx - Trình xem trước, phát media và tải tệp tin toàn diện
 */

import React, { useState, useEffect } from "react";
import type { CloudFile, TelegramConfig } from "../types";
import { FileIcon } from "./FileIcon";
import { getCachedFileData } from "../services/fileStorage";
import {
  ChevronLeft,
  Share2,
  Trash2,
  Star,
  RefreshCw,
  Folder,
  Calendar,
  HardDrive,
  ZoomIn,
  ZoomOut,
  Play,
  Pause,
  DownloadCloud,
  CheckCircle2,
  Rocket,
  X,
} from "lucide-react";
import { shareOrSideloadCloudFile, isSideloadableFile } from "../services/shareService";

interface FileViewerProps {
  file: CloudFile | null;
  config: TelegramConfig;
  onClose: () => void;
  onToggleStar: (messageId: number) => void;
  onDeleteFile: (file: CloudFile) => void;
  showToast: (msg: string) => void;
  isCached?: boolean;
  isDownloading?: boolean;
  isPaused?: boolean;
  downloadProgress?: number;
  downloadSpeed?: string;
  onDownloadToApp?: (file: CloudFile) => void;
  onPauseDownload?: (file: CloudFile) => void;
  onResumeDownload?: (file: CloudFile) => void;
  onCancelDownload?: (file: CloudFile) => void;
}

export const FileViewer: React.FC<FileViewerProps> = ({
  file,
  config,
  onClose,
  onToggleStar,
  onDeleteFile,
  showToast,
  isCached = false,
  isDownloading = false,
  isPaused = false,
  downloadProgress,
  downloadSpeed,
  onDownloadToApp,
  onPauseDownload,
  onResumeDownload,
  onCancelDownload,
}) => {
  const [downloadedUrl, setDownloadedUrl] = useState<string | null>(null);
  const [isLocallyCached, setIsLocallyCached] = useState<boolean>(isCached);
  const [scale, setScale] = useState(1);

  useEffect(() => {
    setScale(1);
    if (file?.messageId) {
      getCachedFileData(file.messageId).then((data) => {
        if (data && data.byteLength > 0) {
          const url = URL.createObjectURL(new Blob([data], { type: file.mimeType }));
          setDownloadedUrl(url);
          setIsLocallyCached(true);
        } else {
          setDownloadedUrl(null);
          setIsLocallyCached(isCached);
        }
      });
    }
  }, [file?.messageId, isCached]);

  if (!file) return null;

  // 1. Tải file từ Telegram vào bộ nhớ đệm ứng dụng Cloud (LƯU TẠM - Không ghi vào tệp thiết bị)
  const handleDownloadToApp = () => {
    if (isDownloading || isLocallyCached) return;

    // Ủy thác cho App quản lý tiến trình duy nhất (Tránh 100% xung đột tạo 2 tiến trình tải song song)
    if (onDownloadToApp && file) {
      onDownloadToApp(file);
    }
  };

  // 2. Chia sẻ / Mở trong ứng dụng Sideload (TrollStore, ESign, Scarlet...) hoặc Lưu vào Tệp
  const handleExportToDevice = async () => {
    try {
      showToast(`Đang chuẩn bị "${file.name}"...`);
      await shareOrSideloadCloudFile(config, file, (msg) => {
        showToast(msg);
      });
      showToast("Đã mở menu chia sẻ & cài đặt!");
    } catch (err: any) {
      console.error("Lỗi chia sẻ:", err);
      showToast(`Lỗi chia sẻ: ${err.message || err}`);
    }
  };

  const handleToggleZoom = () => {
    if (file.category !== "image") return;
    setScale((prev) => (prev === 1 ? 2.5 : 1));
  };

  return (
    <div className="fixed inset-0 z-50 bg-black flex flex-col justify-between select-none overflow-hidden animate-in fade-in duration-200">
      {/* Top Header Bar */}
      <div className="pt-[var(--sat)] h-16 px-4 flex items-center justify-between bg-neutral-950/80 backdrop-blur-md border-b border-neutral-800/60 z-20">
        <button
          onClick={onClose}
          className="flex items-center text-blue-400 active:opacity-60 text-sm font-semibold -ml-1 py-2 pr-3"
        >
          <ChevronLeft className="w-5 h-5 mr-0.5" />
          <span>Tệp</span>
        </button>

        <p className="text-xs sm:text-sm font-bold text-white truncate max-w-[200px] sm:max-w-xs text-center">
          {file.name}
        </p>

        {/* Nút Chia sẻ / Xuất tệp ra máy */}
        <button
          onClick={handleExportToDevice}
          className="w-8 h-8 rounded-full bg-neutral-800/80 flex items-center justify-center text-blue-400 active:opacity-60"
          title="Chia sẻ / Xuất ra Tệp thiết bị"
        >
          <Share2 className="w-4 h-4" />
        </button>
      </div>

      {/* Main Center Content Container */}
      <div className="flex-1 overflow-y-auto flex items-center justify-center p-4">
        {/* Trường hợp 1: Hình ảnh */}
        {file.category === "image" ? (
          <div
            onClick={handleToggleZoom}
            className="w-full h-full flex items-center justify-center overflow-hidden cursor-zoom-in"
          >
            <img
              src={downloadedUrl || file.thumbnailUrl || file.url}
              alt={file.name}
              style={{
                transform: `scale(${scale})`,
                transition: "transform 0.25s ease-out",
              }}
              className="max-w-full max-h-[75vh] object-contain rounded-2xl shadow-2xl"
            />
          </div>
        ) : file.category === "video" ? (
          /* Trường hợp 2: Video */
          <div className="w-full h-full flex items-center justify-center">
            <video
              src={downloadedUrl || file.url}
              controls
              playsInline
              autoPlay
              className="max-w-full max-h-[75vh] rounded-2xl shadow-2xl bg-black"
            />
          </div>
        ) : file.category === "audio" ? (
          /* Trường hợp 3: Audio / Nhạc */
          <div className="w-full max-w-sm bg-neutral-900 border border-neutral-800 rounded-3xl p-6 text-center space-y-4 shadow-2xl">
            <div className="flex justify-center">
              <FileIcon file={file} size="xl" />
            </div>
            <div>
              <h3 className="text-base font-bold text-white truncate">{file.name}</h3>
              <p className="text-xs text-neutral-400 mt-1">{file.sizeFormatted}</p>
            </div>
            {downloadedUrl ? (
              <audio src={downloadedUrl} controls className="w-full" autoPlay />
            ) : (
              <button
                onClick={handleDownloadToApp}
                disabled={isDownloading}
                className="w-full py-3 bg-blue-600 hover:bg-blue-500 text-white font-bold rounded-xl text-xs flex items-center justify-center gap-2 active:scale-98 transition-all"
              >
                {isDownloading ? (
                  <>
                    <RefreshCw className="w-4 h-4 animate-spin" />
                    <span>Đang tải vào Cloud app ({downloadProgress || 0}%)...</span>
                  </>
                ) : (
                  <>
                    <Play className="w-4 h-4 fill-white" />
                    <span>Tải vào Cloud app & Phát âm thanh</span>
                  </>
                )}
              </button>
            )}
          </div>
        ) : (
          /* Trường hợp 4: Tài liệu, File nén, Cài đặt IPA/APK, Code, File khác */
          <div className="w-full max-w-sm bg-neutral-900/90 border border-neutral-800/90 backdrop-blur-xl rounded-3xl p-6 text-center space-y-5 shadow-2xl">
            <div className="flex justify-center">
              <FileIcon file={file} size="xl" />
            </div>

            <div>
              <h3 className="text-sm sm:text-base font-bold text-white break-words">
                {file.name}
              </h3>
              <p className="text-xs text-blue-400 font-semibold mt-1">
                {file.sizeFormatted} • {file.extension.toUpperCase() || "TỆP"}
              </p>
            </div>

            {/* Thông số chi tiết */}
            <div className="bg-neutral-800/50 border border-neutral-800 rounded-2xl p-3 text-left space-y-2 text-xs">
              <div className="flex items-center justify-between text-neutral-400">
                <span className="flex items-center gap-1.5">
                  <Calendar className="w-3.5 h-3.5" />
                  <span>Ngày tải lên</span>
                </span>
                <span className="text-white font-medium">
                  {file.date.toLocaleDateString("vi-VN", {
                    day: "numeric",
                    month: "long",
                    year: "numeric",
                  })}
                </span>
              </div>

              {file.folder && file.folder !== "/" && (
                <div className="flex items-center justify-between text-neutral-400 pt-1 border-t border-neutral-800/60">
                  <span className="flex items-center gap-1.5">
                    <Folder className="w-3.5 h-3.5" />
                    <span>Thư mục</span>
                  </span>
                  <span className="text-white font-medium">{file.folder}</span>
                </div>
              )}

              <div className="flex items-center justify-between text-neutral-400 pt-1 border-t border-neutral-800/60">
                <span className="flex items-center gap-1.5">
                  <HardDrive className="w-3.5 h-3.5" />
                  <span>Trạng thái</span>
                </span>
                <span className={`font-semibold ${isLocallyCached ? "text-emerald-400" : "text-neutral-400"}`}>
                  {isLocallyCached ? "Đã lưu tạm trong Cloud app" : "Lưu trữ trên Telegram"}
                </span>
              </div>
            </div>

            {/* Khối Tiến trình hoặc Nút Tải vào Cloud app */}
            {isLocallyCached ? (
              <div className="space-y-2.5 w-full">
                <div className="p-3 bg-emerald-950/40 border border-emerald-500/30 rounded-2xl flex items-center justify-between text-left">
                  <div className="flex items-center gap-2">
                    <CheckCircle2 className="w-5 h-5 text-emerald-400 shrink-0" />
                    <div>
                      <p className="text-xs font-bold text-emerald-400">Đã lưu trong Cloud app</p>
                      <p className="text-[10px] text-neutral-400">Sẵn sàng mở tức thì không tốn mạng</p>
                    </div>
                  </div>
                  <span className="text-[10px] bg-emerald-500/15 text-emerald-300 font-bold px-2 py-0.5 rounded-full border border-emerald-500/25">
                    Offline
                  </span>
                </div>

                {/* Nút Cài đặt Sideload hoặc Xuất / Chia sẻ */}
                {isSideloadableFile(file) ? (
                  <div className="space-y-2 pt-1">
                    <button
                      onClick={handleExportToDevice}
                      className="w-full py-3 px-4 bg-gradient-to-r from-blue-600 via-indigo-600 to-purple-600 hover:opacity-95 active:scale-98 text-white font-bold rounded-2xl text-xs sm:text-sm flex items-center justify-center gap-2 shadow-lg shadow-indigo-500/25 transition-all cursor-pointer"
                    >
                      <Rocket className="w-4 h-4" />
                      <span>Cài đặt Sideload (TrollStore, ESign, Scarlet...)</span>
                    </button>
                    <p className="text-[10px] text-neutral-400 text-center">
                      💡 Mở menu để chọn TrollStore, ESign, Scarlet, Feather hoặc AltStore
                    </p>
                    <button
                      onClick={handleExportToDevice}
                      className="w-full py-2 px-3 bg-neutral-800/80 hover:bg-neutral-700 active:scale-98 text-neutral-300 font-medium rounded-xl text-xs flex items-center justify-center gap-2 transition-all cursor-pointer border border-neutral-700/60"
                    >
                      <Share2 className="w-3.5 h-3.5 text-blue-400" />
                      <span>Lưu vào Tệp / Tùy chọn chia sẻ khác</span>
                    </button>
                  </div>
                ) : (
                  <button
                    onClick={handleExportToDevice}
                    className="w-full py-2.5 px-4 bg-neutral-800/90 hover:bg-neutral-700 active:scale-98 text-neutral-300 font-semibold rounded-xl text-xs flex items-center justify-center gap-2 transition-all cursor-pointer border border-neutral-700/60"
                  >
                    <Share2 className="w-3.5 h-3.5 text-blue-400" />
                    <span>Mở bằng ứng dụng khác (Open In...) / Chia sẻ</span>
                  </button>
                )}
              </div>
            ) : isDownloading ? (
              /* Tiến trình tải xuống thời gian thực có Tạm dừng / Tiếp tục / Hủy */
              <div
                className={`w-full p-4 rounded-2xl space-y-3 text-left border ${
                  isPaused
                    ? "bg-amber-950/20 border-amber-500/40"
                    : "bg-neutral-800/80 border-blue-500/30"
                }`}
              >
                <div className="flex items-center justify-between text-xs font-semibold">
                  <span
                    className={`flex items-center gap-1.5 ${
                      isPaused ? "text-amber-400" : "text-blue-400"
                    }`}
                  >
                    {isPaused ? (
                      <Pause className="w-3.5 h-3.5" />
                    ) : (
                      <RefreshCw className="w-3.5 h-3.5 animate-spin" />
                    )}
                    <span>
                      {isPaused
                        ? "Đã tạm dừng tải"
                        : "Đang tải vào Cloud app..."}
                    </span>
                  </span>
                  <span
                    className={`font-mono font-bold ${
                      isPaused ? "text-amber-400" : "text-blue-400"
                    }`}
                  >
                    {downloadProgress || 0}%
                  </span>
                </div>

                {/* Thanh tiến trình gradient */}
                <div className="w-full bg-neutral-700/60 rounded-full h-2 overflow-hidden">
                  <div
                    className={`h-2 rounded-full transition-all duration-200 ${
                      isPaused
                        ? "bg-gradient-to-r from-amber-500 to-orange-500"
                        : "bg-gradient-to-r from-blue-500 via-indigo-500 to-purple-500"
                    }`}
                    style={{ width: `${downloadProgress || 0}%` }}
                  />
                </div>

                <div className="flex items-center justify-between text-[11px] text-neutral-400">
                  <span>{isPaused ? "Tạm dừng" : `Tốc độ: ${downloadSpeed || "Đang đo..."}`}</span>
                  <span className="text-neutral-300 font-medium">{file.sizeFormatted}</span>
                </div>

                {/* Hàng nút Điều khiển: Tạm dừng / Tiếp tục & Hủy */}
                <div className="flex items-center gap-2 pt-1 border-t border-neutral-700/40">
                  {isPaused ? (
                    <button
                      onClick={() => onResumeDownload && onResumeDownload(file)}
                      className="flex-1 py-2 px-3 bg-blue-600 hover:bg-blue-500 active:scale-98 text-white text-xs font-bold rounded-xl flex items-center justify-center gap-1.5 transition-all cursor-pointer shadow-md shadow-blue-500/20"
                    >
                      <Play className="w-3.5 h-3.5 fill-white" />
                      <span>Tiếp tục tải</span>
                    </button>
                  ) : (
                    <button
                      onClick={() => onPauseDownload && onPauseDownload(file)}
                      className="flex-1 py-2 px-3 bg-amber-600/90 hover:bg-amber-500 active:scale-98 text-white text-xs font-bold rounded-xl flex items-center justify-center gap-1.5 transition-all cursor-pointer shadow-md shadow-amber-500/20"
                    >
                      <Pause className="w-3.5 h-3.5" />
                      <span>Tạm dừng tải</span>
                    </button>
                  )}

                  {onCancelDownload && (
                    <button
                      onClick={() => onCancelDownload(file)}
                      className="py-2 px-3.5 bg-neutral-700/80 hover:bg-red-500/20 hover:text-red-400 active:scale-98 text-neutral-300 text-xs font-semibold rounded-xl flex items-center justify-center gap-1 transition-all cursor-pointer"
                    >
                      <X className="w-3.5 h-3.5" />
                      <span>Hủy</span>
                    </button>
                  )}
                </div>
              </div>
            ) : (
              /* Nút Tải vào Cloud app */
              <button
                onClick={handleDownloadToApp}
                className="w-full py-3.5 bg-blue-600 hover:bg-blue-500 active:scale-98 text-white font-bold rounded-2xl text-xs sm:text-sm flex items-center justify-center gap-2 shadow-lg shadow-blue-500/25 transition-all cursor-pointer"
              >
                <DownloadCloud className="w-4 h-4" />
                <span>Tải vào Cloud app (Lưu tạm)</span>
              </button>
            )}
          </div>
        )}
      </div>

      {/* Bottom Action Bar */}
      <div className="pb-[var(--sab)] h-20 px-8 flex items-center justify-between bg-neutral-950/80 backdrop-blur-md border-t border-neutral-800/60 z-20">
        {/* Nút Đánh dấu sao */}
        <button
          onClick={() => onToggleStar(file.messageId)}
          className={`p-2 transition-transform active:scale-125 ${
            file.isStarred ? "text-amber-400" : "text-neutral-400"
          }`}
          title="Đánh dấu sao"
        >
          <Star className={`w-6 h-6 ${file.isStarred ? "fill-amber-400" : ""}`} />
        </button>

        {/* Nút Phóng to nếu là ảnh */}
        {file.category === "image" && (
          <button
            onClick={handleToggleZoom}
            className="p-2 text-neutral-300 active:scale-125 transition-transform"
            title="Phóng to ảnh"
          >
            {scale > 1 ? <ZoomOut className="w-6 h-6 text-blue-400" /> : <ZoomIn className="w-6 h-6" />}
          </button>
        )}

        {/* Nút Tải vào Cloud app / Tạm dừng / Tiếp tục */}
        <button
          onClick={() => {
            if (isLocallyCached) return;
            if (isDownloading) {
              if (isPaused) {
                onResumeDownload && onResumeDownload(file);
              } else {
                onPauseDownload && onPauseDownload(file);
              }
            } else {
              handleDownloadToApp();
            }
          }}
          className="p-2 text-neutral-300 active:opacity-60 transition-transform active:scale-110 cursor-pointer"
          title={
            isLocallyCached
              ? "Đã lưu tạm trong Cloud app"
              : isDownloading
              ? isPaused
                ? "Chạm để Tiếp tục tải"
                : "Chạm để Tạm dừng tải"
              : "Tải vào Cloud app"
          }
        >
          {isDownloading ? (
            isPaused ? (
              <div className="flex items-center gap-1 text-amber-400 text-xs font-bold font-mono">
                <Play className="w-4 h-4 fill-amber-400" />
                <span>{downloadProgress || 0}%</span>
              </div>
            ) : (
              <div className="flex items-center gap-1 text-blue-400 text-xs font-bold font-mono">
                <Pause className="w-4 h-4 fill-blue-400" />
                <span>{downloadProgress || 0}%</span>
              </div>
            )
          ) : isLocallyCached ? (
            <CheckCircle2 className="w-6 h-6 text-emerald-400" />
          ) : (
            <DownloadCloud className="w-6 h-6" />
          )}
        </button>

        {/* Nút Xóa tệp */}
        <button
          onClick={() => onDeleteFile(file)}
          className="p-2 text-neutral-400 hover:text-red-400 active:text-red-500 transition-colors"
          title="Xóa tệp khỏi Kênh"
        >
          <Trash2 className="w-6 h-6" />
        </button>
      </div>
    </div>
  );
};
