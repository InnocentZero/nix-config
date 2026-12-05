#| # Desktop audio
#|
#| I use PipeWire for desktop audio with ALSA and PulseAudio compatibility, including
#| 32-bit ALSA clients. RTKit lets audio threads get real-time scheduling.
#|
{
  security.rtkit.enable = true;
  services.pulseaudio.enable = false;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
}
