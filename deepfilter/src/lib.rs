// A C interface to DeepFilterNet 3 for Rekodr: mono 48 kHz f32 audio in frames of rdf_frame() samples. The output
// trails the input by rdf_delay() samples. The settings are the deep-filter command line's defaults.
use std::panic::catch_unwind;

use df::tract::{DfParams, DfTract, RuntimeParams};
use ndarray::prelude::*;

pub struct Rdf(DfTract);

/// A new state; null if the model doesn't load. atten_lim_db: how far noise is taken down (100 = no limit).
#[no_mangle]
pub extern "C" fn rdf_create(atten_lim_db: f32) -> *mut Rdf {
    catch_unwind(|| {
        let rp = RuntimeParams::default_with_ch(1)
            .with_atten_lim(atten_lim_db)
            .with_thresholds(-15., 35., 35.);
        match DfTract::new(DfParams::default(), &rp) {
            Ok(m) => Box::into_raw(Box::new(Rdf(m))),
            Err(_) => std::ptr::null_mut(),
        }
    })
    .unwrap_or(std::ptr::null_mut())
}

/// Samples in a frame (480 at 48 kHz).
#[no_mangle]
pub unsafe extern "C" fn rdf_frame(st: *const Rdf) -> usize {
    (*st).0.hop_size
}

/// Samples the output trails the input: the STFT's overlap and the model's lookahead.
#[no_mangle]
pub unsafe extern "C" fn rdf_delay(st: *const Rdf) -> usize {
    let m = &(*st).0;
    m.fft_size - m.hop_size + m.lookahead * m.hop_size
}

/// One frame from `input` to `output` (rdf_frame() samples each). Returns 0, or -1 if it failed (output is silence).
#[no_mangle]
pub unsafe extern "C" fn rdf_process(st: *mut Rdf, input: *const f32, output: *mut f32) -> i32 {
    let m = &mut (*st).0;
    let n = m.hop_size;
    let x = ArrayView2::from_shape_ptr((1, n), input);
    let y = ArrayViewMut2::from_shape_ptr((1, n), output);
    match m.process(x, y) {
        Ok(_) => 0,
        Err(_) => {
            std::ptr::write_bytes(output, 0, n);
            -1
        }
    }
}

#[no_mangle]
pub unsafe extern "C" fn rdf_free(st: *mut Rdf) {
    if !st.is_null() {
        drop(Box::from_raw(st));
    }
}
