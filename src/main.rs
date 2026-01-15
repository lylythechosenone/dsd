use marlin::{
    spade::prelude::spade,
    verilator::{AsVerilatedModel, PortDirection, VerilatedModelConfig, VerilatorRuntime},
};

use camino::Utf8PathBuf;

use libloading::Library;

fn main() {
    test_add();
    test_mul2();
    test_mul3();
    test_cmp();
}

macro_rules! test {
    (struct $name:ident($module:literal); let $model:ident($vcd:literal); for $i:ident in ($iter:expr) $body:block) => {
        #[spade(src = "src/main.spade", name = $module)]
        struct $name;

        let runtime = VerilatorRuntime::new(&Utf8PathBuf::from_path_buf(std::env::temp_dir()).unwrap(), &[&Utf8PathBuf::from(env!("SPADE_SV"))], &[], [], Default::default()).unwrap();

        struct DummyModel<'a>($name<'a>);
        impl<'a> AsVerilatedModel<'a> for DummyModel<'a> {
            fn name() -> &'static str {
                <$name as AsVerilatedModel>::name()
            }
            fn source_path() -> &'static str {
                env!("SPADE_SV")
            }
            fn ports() -> &'static [(&'static str, usize, usize, PortDirection)] {
                <$name as AsVerilatedModel>::ports()
            }
            fn init_from(library: &'a Library, tracing_enabled: bool) -> Self {
                DummyModel(<$name as AsVerilatedModel>::init_from(library, tracing_enabled))
            }
            unsafe fn model(&self) -> *mut std::ffi::c_void {
                unsafe { self.0.model() }
            }
        }

        let mut $model = runtime.create_model::<DummyModel>(&VerilatedModelConfig { enable_tracing: true, ..Default::default() }).unwrap().0;
        let mut vcd = $model.open_vcd($vcd);
        let mut timestamp = 0;

        for $i in $iter {
            $body

            $model.eval();
            vcd.dump(timestamp);
            timestamp += 1;
        }
    }
}

fn test_add() {
    test! {
        struct Add("add_wrapper");
        let model("add.vcd");
        for i in (0..=512) {
            model.a = (i >> 5) as u8;
            model.b = ((i >> 1) & 0b1111) as u8;
            model.c = (i & 1) as u8;
        }
    }
}

fn test_mul2() {
    test! {
        struct Mul("mul2_wrapper");
        let model("mul2.vcd");
        for i in (0..=16) {
            model.a = (i >> 2) as u8;
            model.b = (i & 0b11) as u8;
        }
    }
}

fn test_mul3() {
    test! {
        struct Mul("mul3_wrapper");
        let model("mul3.vcd");
        for i in (0..=64) {
            model.a = (i >> 3) as u8;
            model.b = (i & 0b111) as u8;
        }
    }
}

fn test_cmp() {
    test! {
        struct Cmp("cmp_wrapper");
        let model("cmp.vcd");
        for i in (0..=256) {
            model.a = (i >> 4) as u8;
            model.b = (i & 0b1111) as u8;
        }
    }
}
