"""Analysis thresholds.

Every number here is a starting value, NOT a validated accuracy figure.
M0 exists to replace these with values measured on real recordings
(`coreguitar evaluate`). Change them in one place.
"""

from __future__ import annotations

import hashlib
import json
from dataclasses import dataclass, asdict


@dataclass(frozen=True)
class Thresholds:
    # --- input quality ---
    min_duration_s: float = 2.0
    silence_dbfs: float = -55.0
    clip_level: float = 0.99
    clip_fraction_reject: float = 0.0005
    snr_reject_db: float = 15.0
    snr_degraded_db: float = 25.0
    degraded_confidence_factor: float = 0.7

    # --- unsupported-input heuristics (placeholders; tune in M0) ---
    polyphony_harmonicity_max: float = 0.55
    polyphony_second_pitch_min: float = 0.35
    # Attacks rising less than this (800-3000 Hz band) had unreliable onset times on synthetic tests.
    reliable_attack_rise_db: float = 6.0
    distortion_decay_db_max: float = 1.5
    distortion_hf_ratio_db_min: float = -12.0
    min_pitched_note_fraction: float = 0.5

    # --- timing ---
    timing_tolerance_ms: float = 20.0
    # Measurement uncertainty of the onset/click pipeline itself. Placeholder
    # until M0 measures it; deviations within tolerance+uncertainty are low confidence.
    timing_uncertainty_ms: float = 10.0
    drift_min_r2: float = 0.5
    drift_min_notes: int = 6
    min_reliable_ioi_s: float = 0.09
    # These ratios identify a steady half-time or double-time interpretation, not a gradual drift.
    rhythm_ratio_tolerance: float = 0.2
    rhythm_min_pairs: int = 4
    rhythm_min_consistency: float = 0.75
    # Exclude ordinary onset uncertainty from the count-in window.
    count_in_timing_tolerance_ms: float = 30.0
    # Probe after a click for a voiced, stable guitar pitch so coincident notes are not masked.
    click_pitch_probe_start_s: float = 0.03
    click_pitch_probe_end_s: float = 0.14
    click_pitch_min_frames: int = 3
    click_pitch_max_spread_semitones: float = 0.5
    click_pitch_min_probability: float = 0.45
    # Retain loud attacks without a stable pitch only when they exceed measured click residue.
    click_attack_ratio: float = 2.5

    # --- pitch ---
    tuning_offset_report_cents: float = 15.0
    note_intonation_cents: float = 25.0
    # String-level tuning requires several stable notes separated from the take-wide median.
    string_tuning_report_cents: float = 15.0
    string_tuning_min_notes: int = 2
    string_tuning_max_spread_cents: float = 12.0

    # --- dynamics / articulation ---
    attack_weak_db: float = 6.0
    attack_spread_db: float = 3.0
    cut_short_fraction: float = 0.5

    # --- experimental detectors (always capped confidence) ---
    experimental_confidence_cap: float = 0.4
    ringing_rel_db: float = -10.0
    buzz_excess_db: float = 6.0

    # --- tone check (descriptive labels only; placeholders, uncalibrated on real pedals) ---
    # Ask for more headroom before the recording approaches digital full scale; not M0-calibrated.
    tone_level_hot_dbfs: float = -3.0
    tone_level_low_dbfs: float = -30.0
    # Harmonics 5-20 vs 1-4. Clean synthetic plucks read about -15 to -13.5 dB. Even a square wave
    # only reaches about -11, so a squashed (low crest) and sustained (low decay) envelope also counts as drive.
    tone_drive_light_ratio_db: float = -10.0
    tone_drive_heavy_ratio_db: float = -8.0
    tone_drive_light_crest_db: float = 9.0
    tone_drive_heavy_crest_db: float = 6.0
    tone_drive_heavy_decay_db: float = 1.0
    tone_compressed_crest_db: float = 9.0
    tone_compressed_attack_spread_db: float = 1.5
    tone_bright_centroid_hz: float = 2500.0
    tone_dark_centroid_hz: float = 700.0
    # Digital-silence floor between notes; a room mic never gets this quiet.
    tone_gate_floor_dbfs: float = -85.0
    tone_hum_prominence_db: float = 15.0

    # --- prioritisation ---
    max_priorities: int = 3
    min_priority_confidence: float = 0.5
    # Low-confidence findings are omitted from user-facing results, including experimental hints.
    min_finding_confidence: float = 0.3

    def to_dict(self) -> dict:
        return asdict(self)

    def hash(self) -> str:
        return hashlib.sha256(json.dumps(self.to_dict(), sort_keys=True).encode()).hexdigest()[:12]


DEFAULT = Thresholds()

# Analysis sample rate and hop sizes.
SR = 22050
ONSET_HOP = 128
PITCH_HOP = 256
PITCH_FRAME = 2048
GUITAR_FMIN = 65.0
GUITAR_FMAX = 1400.0
GUITAR_BAND_MAX_HZ = 3000.0

# Click track contract (shared by generator and detector).
CLICK_FREQ_HZ = 4000.0
CLICK_DUR_S = 0.025
CLICK_BAND = (3400.0, 4600.0)
LEAD_SILENCE_S = 2.0
TAIL_S = 1.5
