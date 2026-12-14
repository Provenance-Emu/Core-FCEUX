// Boots a generated NES program through the FCEUX driver API, as Provenance's
// bridge does, and checks video, audio and save states.
#include <fceux/fceu.h>
#include <fceux/driver.h>
#include <fceux/emufile.h>
#include <fceux/palette.h>
#include <fceux/state.h>

#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
#include <unistd.h>

// Palette RAM, from the engine's ppu.cpp; its header (debug.h) is not exported.
extern uint8 PALRAM[0x20];

// The driver side of the API; Provenance's bridge implements these.
bool turbo = false;
bool swapDuty = false;
int dendy = 0;
int pal_emulation = 0;
int closeFinishedMovie = 0;
int eoptions = 0;
int KillFCEUXonFrame = 0;
void FCEUD_SetInput(bool, bool, ESI, ESI, ESIFC) {}
void FCEUD_SetPalette(unsigned char, unsigned char, unsigned char, unsigned char) {}
void FCEUD_GetPalette(unsigned char, unsigned char *r, unsigned char *g, unsigned char *b) { *r = *g = *b = 0; }
uint64 FCEUD_GetTime(void) { return 0; }
uint64 FCEUD_GetTimeFreq(void) { return 0; }
const char *GetKeyboard(void) { return ""; }
int FCEUD_ShowStatusIcon(void) { return 0; }
int FCEUD_SendData(void *, uint32) { return 1; }
int FCEUD_RecvData(void *, uint32) { return 1; }
FILE *FCEUD_UTF8fopen(const char *fn, const char *mode) { return fopen(fn, mode); }
EMUFILE_FILE *FCEUD_UTF8_fstream(const char *fn, const char *m) { return new EMUFILE_FILE(fn, m); }
void FCEUD_NetplayText(uint8 *) {}
void FCEUD_NetworkClose(void) {}
void FCEUD_VideoChanged(void) {}
bool FCEUD_ShouldDrawInputAids() { return false; }
bool FCEUD_PauseAfterPlayback() { return false; }
void FCEUI_AviVideoUpdate(const unsigned char *) {}
bool FCEUI_AviEnableHUDrecording() { return false; }
bool FCEUI_AviIsRecording(void) { return false; }
bool FCEUI_AviDisableMovieMessages() { return true; }
FCEUFILE *FCEUD_OpenArchiveIndex(ArchiveScanRecord &, std::string &, int) { return 0; }
FCEUFILE *FCEUD_OpenArchiveIndex(ArchiveScanRecord &, std::string &, int, int *) { return 0; }
FCEUFILE *FCEUD_OpenArchive(ArchiveScanRecord &, std::string &, std::string *) { return 0; }
FCEUFILE *FCEUD_OpenArchive(ArchiveScanRecord &, std::string &, std::string *, int *) { return 0; }
ArchiveScanRecord FCEUD_ScanArchive(std::string) { return ArchiveScanRecord(); }
void FCEUD_PrintError(const char *s) { fprintf(stderr, "fceux: %s\n", s); }
void FCEUD_Message(const char *s) { fputs(s, stderr); }
void RefreshThrottleFPS(void) {}
void GetMouseData(uint32 (&md)[3]) { md[0] = md[1] = md[2] = 0; }
void FCEUD_DebugBreakpoint(int) {}
void FCEUD_FlushTrace() {}
const char *FCEUD_GetCompilerString() { return "clang"; }
void FCEUI_UseInputPreset(int) {}
void FCEUD_SoundToggle(void) {}
void FCEUD_SoundVolumeAdjust(int) {}
void FCEUD_SaveStateAs(void) {}
void FCEUD_LoadStateFrom(void) {}
void FCEUD_MovieRecordTo(void) {}
void FCEUD_MovieReplayFrom(void) {}
void FCEUD_AviRecordTo(void) {}
void FCEUD_AviStop(void) {}
void FCEUD_SetEmulationSpeed(int) {}
void FCEUD_TurboOn(void) {}
void FCEUD_TurboOff(void) {}
void FCEUD_TurboToggle(void) {}
void FCEUD_ToggleStatusIcon(void) {}
void FCEUD_HideMenuToggle(void) {}

static void fail(int code, const char *what) {
    fprintf(stderr, "smoke: %s\n", what);
    exit(code);
}

// iNES, mapper 0, one 16 KiB PRG bank and one 8 KiB CHR bank. The program
// waits for the PPU, sets the backdrop to colour $21 with rendering off and
// then counts in zero page forever, with pulse 1 playing about 440 Hz.
static std::vector<uint8_t> nes_rom() {
    std::vector<uint8_t> rom(16 + 0x4000 + 0x2000, 0);
    const uint8_t header[] = {'N', 'E', 'S', 0x1A, 1, 1, 0, 0};
    memcpy(rom.data(), header, sizeof(header));
    const uint8_t program[] = {
        0x78, 0xD8, 0xA2, 0xFF, 0x9A,             // sei; cld; ldx #$ff; txs
        0xAD, 0x02, 0x20,                         // lda $2002
        0xAD, 0x02, 0x20, 0x10, 0xFB,             // wait: lda $2002; bpl wait
        0xAD, 0x02, 0x20, 0x10, 0xFB,             // wait: lda $2002; bpl wait
        0xA9, 0x3F, 0x8D, 0x06, 0x20,             // lda #$3f; sta $2006
        0xA9, 0x00, 0x8D, 0x06, 0x20,             // lda #$00; sta $2006
        0xA9, 0x21, 0x8D, 0x07, 0x20,             // lda #$21; sta $2007
        0xA9, 0x00, 0x8D, 0x06, 0x20, 0x8D, 0x06, 0x20, // vram address back to 0
        0x8D, 0x01, 0x20,                         // sta $2001: rendering off
        0xA9, 0x01, 0x8D, 0x15, 0x40,             // lda #$01; sta $4015: pulse 1 on
        0xA9, 0xBF, 0x8D, 0x00, 0x40,             // lda #$bf; sta $4000: 50% duty, constant volume 15
        0xA9, 0xFD, 0x8D, 0x02, 0x40,             // lda #$fd; sta $4002: period $0fd, about 440 Hz
        0xA9, 0x00, 0x8D, 0x03, 0x40,             // lda #$00; sta $4003
        0xE6, 0x00, 0x4C, 0x40, 0xC0,             // loop: inc $00; jmp loop
    };
    static_assert(sizeof(program) == 0x40 + 5, "the loop starts at $C040");
    memcpy(&rom[16], program, sizeof(program));
    const uint8_t vectors[] = {0x00, 0xC0, 0x00, 0xC0, 0x00, 0xC0};  // NMI, reset, IRQ
    memcpy(&rom[16 + 0x3FFA], vectors, sizeof(vectors));
    return rom;
}

struct Frame {
    std::vector<uint8> video;
    std::vector<int32> sound;
    std::vector<uint8> ram;
};

static Frame emulate() {
    uint8 *video = nullptr;
    int32 *sound = nullptr;
    int32 samples = 0;
    FCEUI_Emulate(&video, &sound, &samples, 0);
    if (!video) fail(4, "no video buffer");
    Frame frame;
    frame.video.assign(video, video + 256 * 240);
    if (samples < 0 || (samples > 0 && !sound)) fail(4, "bad audio buffer");
    if (samples > 0) frame.sound.assign(sound, sound + samples);
    frame.ram.assign(RAM, RAM + 0x800);
    return frame;
}

int main() {
    char path[] = "/tmp/fceux-smoke-XXXXXX";
    int fd = mkstemp(path);
    if (fd < 0) fail(1, "cannot create the ROM file");
    const std::vector<uint8_t> rom = nes_rom();
    if (write(fd, rom.data(), rom.size()) != (ssize_t)rom.size()) fail(1, "cannot write the ROM file");
    close(fd);

    if (!FCEUI_Initialize()) fail(2, "FCEUI_Initialize failed");
    FCEUI_SetSoundVolume(256);
    FCEUI_Sound(48000);
    FCEUGI *game = FCEUI_LoadGame(path, 1, true);
    unlink(path);
    if (!game) fail(3, "FCEUI_LoadGame failed");
    static uint32 pad = 0;
    FCEUI_SetInput(0, SI_GAMEPAD, &pad, 0);
    FCEU_ResetPalette();

    Frame frame;
    size_t total = 0;
    for (int i = 0; i < 60; i++) {
        frame = emulate();
        total += frame.sound.size();
    }
    // XBuf holds palette indices; the backdrop fills a frame with rendering off.
    const long backdrop = std::count_if(frame.video.begin(), frame.video.end(), [](uint8 p) { return (p & 0x3F) == 0x21; });
    if (backdrop != 256 * 240) fail(5, "the backdrop is not colour $21");
    if (total < 47000 || total > 49000) fail(6, "60 frames are not about one second of 48 kHz audio");
    if (frame.sound.empty()) fail(7, "the last frame has no audio");
    const int32 lo = *std::min_element(frame.sound.begin(), frame.sound.end());
    const int32 hi = *std::max_element(frame.sound.begin(), frame.sound.end());
    if (hi - lo < 1000) fail(7, "pulse 1 is silent");

    // A state saved now must replay the next frames' video and RAM exactly, frame by frame. Audio
    // is left out: FCEUX states don't carry the sound filter's buffered samples.
    std::vector<uint8> state;
    {
        EMUFILE_MEMORY out(&state);
        if (!FCEUSS_SaveMS(&out, 0)) fail(8, "FCEUSS_SaveMS failed");
    }
    if (state.empty()) fail(8, "the save state is empty");
    const std::vector<uint8> saved_ram(RAM, RAM + 0x800);
    std::vector<Frame> expected;
    for (int i = 0; i < 10; i++) expected.push_back(emulate());
    if (std::none_of(expected.begin(), expected.end(), [&](const Frame &f) { return f.ram[0] != saved_ram[0]; }))
        fail(14, "the program's counter at $00 never changed");
    // Change the backdrop and a RAM byte behind the program's back, so the checks
    // below show whether loading the state restores palette RAM and work RAM.
    PALRAM[0] = 0x0F;
    RAM[0x10] = ~saved_ram[0x10];
    if (emulate().video == expected.back().video) fail(10, "changing palette RAM did not change the picture");
    {
        EMUFILE_MEMORY in(&state);
        if (!FCEUSS_LoadFP(&in, SSLOADPARAM_NOBACKUP)) fail(9, "FCEUSS_LoadFP failed");
    }
    if (memcmp(saved_ram.data(), RAM, 0x800) != 0) fail(11, "loading the state did not restore RAM");
    for (int i = 0; i < 10; i++) {
        const Frame replay = emulate();
        if (replay.video != expected[i].video) fail(12, "replayed video differs");
        if (replay.ram != expected[i].ram) fail(13, "replayed RAM differs");
    }

    FCEUI_CloseGame();
    FCEUI_Kill();
    puts("smoke: ok");
    return 0;
}
