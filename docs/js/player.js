/**
 * EXOTIC MUSIC - Live Web Audio Player Engine
 * Real in-browser audio playback with seek, volume, queue and controls
 */

const EXOTIC_PLAYLIST = [
  {
    id: "1",
    title: "ANYWAY",
    artist: "Cheema Y, Gur Sidhu",
    album: "Anyway EP",
    cover: "https://c.saavncdn.com/647/ANYWAY-Punjabi-2023-20260507164257-500x500.jpg",
    audio: "https://aac.saavncdn.com/647/8c14d9b4b0e51ee1fc4ffc979cf887cf_320.mp4"
  },
  {
    id: "2",
    title: "Softly",
    artist: "Karan Aujla, Ikky",
    album: "Making Memories",
    cover: "https://c.saavncdn.com/artists/Karan_Aujla_005_20260925061936_500x500.jpg",
    audio: "https://aac.saavncdn.com/439/d8544ea1d7b38466e3fa18f9df0ba54a_320.mp4"
  },
  {
    id: "3",
    title: "Tauba Tauba",
    artist: "Karan Aujla",
    album: "Bad Newz",
    cover: "https://c.saavncdn.com/artists/Karan_Aujla_005_20260925061936_500x500.jpg",
    audio: "https://aac.saavncdn.com/712/3667499ca309da41846b45eb3ef7110e_320.mp4"
  },
  {
    id: "4",
    title: "Cheques",
    artist: "Shubh",
    album: "Still Rollin",
    cover: "https://c.saavncdn.com/artists/Shubh_000_20220921112507_500x500.jpg",
    audio: "https://aac.saavncdn.com/131/a96c3a03362a9386c624c9c279415c46_320.mp4"
  },
  {
    id: "5",
    title: "295",
    artist: "Sidhu Moose Wala",
    album: "Moosetape",
    cover: "https://c.saavncdn.com/artists/Sidhu_Moose_Wala_004_20250617183705_500x500.jpg",
    audio: "https://aac.saavncdn.com/001/a34bbcd92040c5f2b8ba3ea813739775_320.mp4"
  },
  {
    id: "6",
    title: "Starboy",
    artist: "The Weeknd, Daft Punk",
    album: "Starboy",
    cover: "https://c.saavncdn.com/artists/The_Weeknd_002_20241003071400_500x500.jpg",
    audio: "https://aac.saavncdn.com/393/d12975aa54d5d95e7807823f46f3325e_320.mp4"
  },
  {
    id: "7",
    title: "Kesariya",
    artist: "Arijit Singh, Pritam",
    album: "Brahmastra",
    cover: "https://c.saavncdn.com/artists/Arijit_Singh_004_20241118063717_500x500.jpg",
    audio: "https://aac.saavncdn.com/274/c77d5ec423d201c13d789e5c4644da09_320.mp4"
  }
];

class ExoticPlayer {
  constructor() {
    this.audio = new Audio();
    this.currentIndex = 0;
    this.isPlaying = false;
    this.isShuffle = false;
    this.isRepeat = false;
    this.likedSongs = new Set();

    this.initElements();
    this.attachEvents();
    this.loadSong(0, false);
  }

  initElements() {
    this.thumbEl = document.getElementById("playerThumb");
    this.titleEl = document.getElementById("playerTitle");
    this.artistEl = document.getElementById("playerArtist");
    this.playBtn = document.getElementById("playerPlayBtn");
    this.prevBtn = document.getElementById("playerPrevBtn");
    this.nextBtn = document.getElementById("playerNextBtn");
    this.shuffleBtn = document.getElementById("playerShuffleBtn");
    this.repeatBtn = document.getElementById("playerRepeatBtn");
    this.likeBtn = document.getElementById("playerLikeBtn");
    this.seekBar = document.getElementById("playerSeekBar");
    this.currTimeEl = document.getElementById("playerCurrTime");
    this.totalTimeEl = document.getElementById("playerTotalTime");
    this.volumeBar = document.getElementById("playerVolumeBar");
  }

  attachEvents() {
    if (this.playBtn) this.playBtn.addEventListener("click", () => this.togglePlay());
    if (this.prevBtn) this.prevBtn.addEventListener("click", () => this.prevSong());
    if (this.nextBtn) this.nextBtn.addEventListener("click", () => this.nextSong());
    if (this.shuffleBtn) this.shuffleBtn.addEventListener("click", () => this.toggleShuffle());
    if (this.repeatBtn) this.repeatBtn.addEventListener("click", () => this.toggleRepeat());
    if (this.likeBtn) this.likeBtn.addEventListener("click", () => this.toggleLike());

    // Audio Element Events
    this.audio.addEventListener("timeupdate", () => this.onTimeUpdate());
    this.audio.addEventListener("ended", () => this.onEnded());
    this.audio.addEventListener("loadedmetadata", () => {
      if (this.totalTimeEl) {
        this.totalTimeEl.textContent = this.formatTime(this.audio.duration);
      }
    });

    // Seek
    if (this.seekBar) {
      this.seekBar.addEventListener("input", (e) => {
        const pct = e.target.value;
        if (this.audio.duration) {
          this.audio.currentTime = (pct / 100) * this.audio.duration;
        }
      });
    }

    // Volume
    if (this.volumeBar) {
      this.volumeBar.addEventListener("input", (e) => {
        this.audio.volume = e.target.value / 100;
      });
    }

    // Connect all card play buttons
    document.addEventListener("click", (e) => {
      const card = e.target.closest("[data-track-index]");
      if (card) {
        const idx = parseInt(card.getAttribute("data-track-index"), 10);
        if (!isNaN(idx)) {
          this.loadSong(idx, true);
        }
      }
    });
  }

  loadSong(index, autoPlay = true) {
    if (index < 0 || index >= EXOTIC_PLAYLIST.length) return;
    this.currentIndex = index;
    const song = EXOTIC_PLAYLIST[index];

    if (this.thumbEl) this.thumbEl.src = song.cover;
    if (this.titleEl) this.titleEl.textContent = song.title;
    if (this.artistEl) this.artistEl.textContent = song.artist;
    if (this.likeBtn) {
      this.likeBtn.classList.toggle("liked", this.likedSongs.has(song.id));
      this.likeBtn.innerHTML = this.likedSongs.has(song.id) ? "♥" : "♡";
    }

    this.audio.src = song.audio;
    this.audio.load();

    if (autoPlay) {
      this.play();
    }
  }

  play() {
    this.audio.play().then(() => {
      this.isPlaying = true;
      this.updatePlayBtnState();
    }).catch((err) => {
      console.warn("Autoplay was prevented by browser policy:", err);
      this.isPlaying = false;
      this.updatePlayBtnState();
    });
  }

  pause() {
    this.audio.pause();
    this.isPlaying = false;
    this.updatePlayBtnState();
  }

  togglePlay() {
    if (this.isPlaying) {
      this.pause();
    } else {
      this.play();
    }
  }

  updatePlayBtnState() {
    if (!this.playBtn) return;
    if (this.isPlaying) {
      this.playBtn.innerHTML = `<svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor"><rect x="6" y="4" width="4" height="16"/><rect x="14" y="4" width="4" height="16"/></svg>`;
      this.playBtn.setAttribute("title", "Pause");
    } else {
      this.playBtn.innerHTML = `<svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor"><path d="M8 5v14l11-7z"/></svg>`;
      this.playBtn.setAttribute("title", "Play");
    }
  }

  nextSong() {
    if (this.isShuffle) {
      let rand = Math.floor(Math.random() * EXOTIC_PLAYLIST.length);
      while (rand === this.currentIndex && EXOTIC_PLAYLIST.length > 1) {
        rand = Math.floor(Math.random() * EXOTIC_PLAYLIST.length);
      }
      this.loadSong(rand, true);
    } else {
      let next = this.currentIndex + 1;
      if (next >= EXOTIC_PLAYLIST.length) next = 0;
      this.loadSong(next, true);
    }
  }

  prevSong() {
    if (this.audio.currentTime > 3) {
      this.audio.currentTime = 0;
      return;
    }
    let prev = this.currentIndex - 1;
    if (prev < 0) prev = EXOTIC_PLAYLIST.length - 1;
    this.loadSong(prev, true);
  }

  toggleShuffle() {
    this.isShuffle = !this.isShuffle;
    if (this.shuffleBtn) {
      this.shuffleBtn.style.color = this.isShuffle ? "#FF6D00" : "var(--text-secondary)";
    }
  }

  toggleRepeat() {
    this.isRepeat = !this.isRepeat;
    if (this.repeatBtn) {
      this.repeatBtn.style.color = this.isRepeat ? "#FF6D00" : "var(--text-secondary)";
    }
  }

  toggleLike() {
    const song = EXOTIC_PLAYLIST[this.currentIndex];
    if (this.likedSongs.has(song.id)) {
      this.likedSongs.delete(song.id);
    } else {
      this.likedSongs.add(song.id);
    }
    if (this.likeBtn) {
      const isLiked = this.likedSongs.has(song.id);
      this.likeBtn.classList.toggle("liked", isLiked);
      this.likeBtn.innerHTML = isLiked ? "♥" : "♡";
    }
  }

  onTimeUpdate() {
    if (!this.audio.duration) return;
    const current = this.audio.currentTime;
    const duration = this.audio.duration;
    const progress = (current / duration) * 100;

    if (this.seekBar) this.seekBar.value = progress;
    if (this.currTimeEl) this.currTimeEl.textContent = this.formatTime(current);
  }

  onEnded() {
    if (this.isRepeat) {
      this.audio.currentTime = 0;
      this.play();
    } else {
      this.nextSong();
    }
  }

  formatTime(secs) {
    if (isNaN(secs) || secs < 0) return "0:00";
    const m = Math.floor(secs / 60);
    const s = Math.floor(secs % 60);
    return `${m}:${s < 10 ? "0" : ""}${s}`;
  }
}

// Instantiate on load
document.addEventListener("DOMContentLoaded", () => {
  window.exoticPlayer = new ExoticPlayer();
});
