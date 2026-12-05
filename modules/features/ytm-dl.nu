# Download YouTube Music / YouTube audio as tagged Opus into ~/Downloads/ytm_YYYY_MM_DD_HH_MM
def --wrapped main [...args: string] {
  if ($args | is-empty) {
    print "Usage: ytm-dl <url>... [extra yt-dlp flags]"
    return
  }

  let downloads = ($env.XDG_DOWNLOAD_DIR? | default $"($env.HOME)/Downloads")
  let stamp = (date now | format date "%Y_%m_%d_%H_%M")
  let out_dir = $"($downloads)/ytm_($stamp)"
  mkdir $out_dir

  print $"==> Downloading to ($out_dir)"

  let exit_code = try {
    (
      ^yt-dlp
      -f "bestaudio/best"
      -x
      --audio-format opus
      --audio-quality 0
      --replace-in-metadata "uploader,artist" " - Topic$" ""
      --parse-metadata "playlist_index:%(track_number)s"
      --embed-metadata
      --convert-thumbnails jpg
      --ppa "ThumbnailsConvertor:-q:v 2 -vf crop='if(gt(ih,iw),iw,ih)':'if(gt(iw,ih),ih,iw)'"
      --embed-thumbnail
      -P $out_dir
      -o "%(playlist_index&{:02d} - |)s%(artist,uploader)s - %(track,title)s.%(ext)s"
      ...$args
    )
    0
  } catch { |err|
    $err.exit_code? | default 1
  }

  if $exit_code == 0 {
    print $"==> Saved in: ($out_dir)"
  }
  exit $exit_code
}
