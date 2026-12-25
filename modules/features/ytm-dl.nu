# Stage tagged Opus audio for music import.
#
# Output goes in a timestamped folder under XDG_DOWNLOAD_DIR or ~/Downloads.
# Extra options are forwarded to yt-dlp.
def --wrapped main [
  ...args: string # Input URLs and extra yt-dlp options
] {
  if ($args | is-empty) or $args in [[--help] [-h]] {
    return (help main)
  }

  let downloads = ($env.XDG_DOWNLOAD_DIR? | default $"($env.HOME)/Downloads")
  let stamp = (date now | format date "%Y_%m_%d_%H_%M")
  let out_dir = ($downloads | path join $"ytm_($stamp)")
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
      --parse-metadata "%(playlist_index,track_number|)s:^(?P<track_number>[0-9]+)?$"
      --embed-metadata
      --convert-thumbnails jpg
      --ppa "ThumbnailsConvertor:-q:v 2 -vf crop=(iw+ih-abs(iw-ih))/2:(iw+ih-abs(iw-ih))/2"
      --embed-thumbnail
      -P $out_dir
      -o "%(playlist_index&{:02d} - |)s%(artist,uploader)s - %(track,title)s.%(ext)s"
      ...$args
    )
    0
  } catch {|err|
    $err.exit_code? | default 1
  }

  if $exit_code == 0 {
    print $"==> Saved in: ($out_dir)"
  }
  exit $exit_code
}
