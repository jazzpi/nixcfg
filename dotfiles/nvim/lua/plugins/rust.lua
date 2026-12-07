return {
  {
    "mrcjkb/rustaceanvim",
    optional = true,
    opts = {
      dap = {
        -- codelldb <1.12.3 skips the toolchain's Rust formatters (Vec etc.) when `lldb_commands` is
        -- missing, which newer toolchains no longer ship. rustaceanvim only defaults this to on for
        -- lldb-dap.
        load_rust_types = true,
      },
    },
  },
}
