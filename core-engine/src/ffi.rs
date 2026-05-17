use crate::dto::{
    AssetDto, CommandResponse, CreateProjectInput, ListAssetsInput, ProjectDto, RegisterAssetInput,
    SearchAssetsInput, SearchResultDto,
};
use crate::engine::CoreEngine;
use crate::engine_version;
use serde::Serialize;
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::sync::Mutex;

#[derive(Debug)]
pub struct CreatorOsEngineHandle {
    engine: Mutex<CoreEngine>,
}

#[no_mangle]
pub extern "C" fn creator_os_engine_version_json() -> *mut c_char {
    to_ffi_json(&CommandResponse::ok(engine_version()))
}

#[no_mangle]
pub unsafe extern "C" fn creator_os_engine_open(
    db_path: *const c_char,
) -> *mut CreatorOsEngineHandle {
    match parse_c_string(db_path).and_then(CoreEngine::open) {
        Ok(engine) => Box::into_raw(Box::new(CreatorOsEngineHandle {
            engine: Mutex::new(engine),
        })),
        Err(_) => std::ptr::null_mut(),
    }
}

#[no_mangle]
pub extern "C" fn creator_os_engine_open_memory() -> *mut CreatorOsEngineHandle {
    match CoreEngine::in_memory() {
        Ok(engine) => Box::into_raw(Box::new(CreatorOsEngineHandle {
            engine: Mutex::new(engine),
        })),
        Err(_) => std::ptr::null_mut(),
    }
}

#[no_mangle]
pub unsafe extern "C" fn creator_os_engine_close(handle: *mut CreatorOsEngineHandle) {
    if !handle.is_null() {
        drop(Box::from_raw(handle));
    }
}

#[no_mangle]
pub unsafe extern "C" fn creator_os_create_project(
    handle: *mut CreatorOsEngineHandle,
    input_json: *const c_char,
) -> *mut c_char {
    let response = with_engine(handle, |engine| {
        let input = parse_json::<CreateProjectInput>(input_json)?;
        engine
            .create_project(input)
            .map(|project| ProjectDto::from(&project))
    })
    .map(CommandResponse::ok)
    .unwrap_or_else(CommandResponse::error);
    to_ffi_json(&response)
}

#[no_mangle]
pub unsafe extern "C" fn creator_os_list_projects(
    handle: *mut CreatorOsEngineHandle,
) -> *mut c_char {
    let response = with_engine(handle, |engine| {
        engine.list_projects().map(|projects| {
            projects
                .iter()
                .map(ProjectDto::from)
                .collect::<Vec<ProjectDto>>()
        })
    })
    .map(CommandResponse::ok)
    .unwrap_or_else(CommandResponse::error);
    to_ffi_json(&response)
}

#[no_mangle]
pub unsafe extern "C" fn creator_os_register_asset(
    handle: *mut CreatorOsEngineHandle,
    input_json: *const c_char,
) -> *mut c_char {
    let response = with_engine(handle, |engine| {
        let input = parse_json::<RegisterAssetInput>(input_json)?;
        engine
            .register_asset(input)
            .map(|asset| AssetDto::from(&asset))
    })
    .map(CommandResponse::ok)
    .unwrap_or_else(CommandResponse::error);
    to_ffi_json(&response)
}

#[no_mangle]
pub unsafe extern "C" fn creator_os_list_assets(
    handle: *mut CreatorOsEngineHandle,
    input_json: *const c_char,
) -> *mut c_char {
    let response = with_engine(handle, |engine| {
        let input = parse_json::<ListAssetsInput>(input_json)?;
        engine
            .list_assets(input)
            .map(|assets| assets.iter().map(AssetDto::from).collect::<Vec<AssetDto>>())
    })
    .map(CommandResponse::ok)
    .unwrap_or_else(CommandResponse::error);
    to_ffi_json(&response)
}

#[no_mangle]
pub unsafe extern "C" fn creator_os_search_assets(
    handle: *mut CreatorOsEngineHandle,
    input_json: *const c_char,
) -> *mut c_char {
    let response = with_engine(handle, |engine| {
        let input = parse_json::<SearchAssetsInput>(input_json)?;
        engine.search_assets(input).map(|results| {
            results
                .iter()
                .map(SearchResultDto::from)
                .collect::<Vec<SearchResultDto>>()
        })
    })
    .map(CommandResponse::ok)
    .unwrap_or_else(CommandResponse::error);
    to_ffi_json(&response)
}

#[no_mangle]
pub unsafe extern "C" fn creator_os_free_string(value: *mut c_char) {
    if !value.is_null() {
        drop(CString::from_raw(value));
    }
}

fn parse_json<T>(input_json: *const c_char) -> Result<T, String>
where
    T: for<'de> serde::Deserialize<'de>,
{
    let value = parse_c_string(input_json)?;
    serde_json::from_str(&value).map_err(|error| error.to_string())
}

fn parse_c_string(input: *const c_char) -> Result<String, String> {
    if input.is_null() {
        return Err("input was null".into());
    }

    unsafe { CStr::from_ptr(input) }
        .to_str()
        .map(str::to_owned)
        .map_err(|error| error.to_string())
}

fn with_engine<T>(
    handle: *mut CreatorOsEngineHandle,
    command: impl FnOnce(&mut CoreEngine) -> Result<T, String>,
) -> Result<T, String> {
    if handle.is_null() {
        return Err("engine handle was null".into());
    }

    let handle = unsafe { &*handle };
    let mut engine = handle
        .engine
        .lock()
        .map_err(|_| "engine lock was poisoned".to_string())?;
    command(&mut engine)
}

fn to_ffi_json<T>(value: &T) -> *mut c_char
where
    T: Serialize,
{
    let json = serde_json::to_string(value).unwrap_or_else(|error| {
        serde_json::to_string(&CommandResponse::<()>::error(error.to_string()))
            .expect("serializing an error response should not fail")
    });

    CString::new(json)
        .expect("serde_json output should not contain interior null bytes")
        .into_raw()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn read_and_free(ptr: *mut c_char) -> String {
        let value = unsafe { CStr::from_ptr(ptr) }.to_str().unwrap().to_owned();
        unsafe { creator_os_free_string(ptr) };
        value
    }

    struct TestEngine {
        handle: *mut CreatorOsEngineHandle,
    }

    impl TestEngine {
        fn new() -> Self {
            let handle = creator_os_engine_open_memory();
            assert!(!handle.is_null());
            Self { handle }
        }
    }

    impl Drop for TestEngine {
        fn drop(&mut self) {
            unsafe { creator_os_engine_close(self.handle) };
        }
    }

    #[test]
    fn exposes_version_as_json_response() {
        let json = read_and_free(creator_os_engine_version_json());
        assert_eq!(json, r#"{"ok":true,"data":"0.1.0"}"#);
    }

    #[test]
    fn creates_project_from_json() {
        let engine = TestEngine::new();
        let input = CString::new(r#"{"name":"Canal principal","description":"Shorts"}"#).unwrap();
        let json =
            read_and_free(unsafe { creator_os_create_project(engine.handle, input.as_ptr()) });

        assert!(json.contains(r#""ok":true"#));
        assert!(json.contains(r#""name":"Canal principal""#));
        assert!(json.contains(r#""description":"Shorts""#));
    }

    #[test]
    fn registers_asset_from_json() {
        let engine = TestEngine::new();
        let project_input =
            CString::new(r#"{"name":"Canal principal","description":null}"#).unwrap();
        let project_json = read_and_free(unsafe {
            creator_os_create_project(engine.handle, project_input.as_ptr())
        });
        let project_id = project_json
            .split(r#""id":""#)
            .nth(1)
            .and_then(|rest| rest.split('"').next())
            .unwrap();
        let input = CString::new(
            format!(
                r#"{{"projectId":"{project_id}","uri":"file:///clip.mp4","kind":"video","title":"Clip","tags":["gameplay"]}}"#
            ),
        )
        .unwrap();
        let json =
            read_and_free(unsafe { creator_os_register_asset(engine.handle, input.as_ptr()) });

        assert!(json.contains(r#""ok":true"#));
        assert!(json.contains(&format!(r#""projectId":"{project_id}""#)));
        assert!(json.contains(r#""kind":"video""#));
        assert!(json.contains(r#""pipelineState":"imported""#));
    }

    #[test]
    fn returns_json_error_for_invalid_input() {
        let engine = TestEngine::new();
        let input = CString::new(r#"{"name":42}"#).unwrap();
        let json =
            read_and_free(unsafe { creator_os_create_project(engine.handle, input.as_ptr()) });

        assert!(json.contains(r#""ok":false"#));
        assert!(json.contains(r#""error":"#));
    }

    #[test]
    fn keeps_state_across_handle_commands() {
        let engine = TestEngine::new();
        let project_input =
            CString::new(r#"{"name":"Canal principal","description":null}"#).unwrap();
        let project_json = read_and_free(unsafe {
            creator_os_create_project(engine.handle, project_input.as_ptr())
        });
        let project_id = project_json
            .split(r#""id":""#)
            .nth(1)
            .and_then(|rest| rest.split('"').next())
            .unwrap();

        let asset_input = CString::new(format!(
            r#"{{"projectId":"{project_id}","uri":"file:///clip.mp4","kind":"video","title":"Gameplay vertical","tags":["gameplay"]}}"#
        ))
        .unwrap();
        let _asset_json = read_and_free(unsafe {
            creator_os_register_asset(engine.handle, asset_input.as_ptr())
        });

        let list_input = CString::new(format!(r#"{{"projectId":"{project_id}"}}"#)).unwrap();
        let list_json =
            read_and_free(unsafe { creator_os_list_assets(engine.handle, list_input.as_ptr()) });
        assert!(list_json.contains(r#""title":"Gameplay vertical""#));

        let search_input = CString::new(format!(
            r#"{{"query":"gameplay","projectId":"{project_id}","limit":10}}"#
        ))
        .unwrap();
        let search_json = read_and_free(unsafe {
            creator_os_search_assets(engine.handle, search_input.as_ptr())
        });
        assert!(search_json.contains(r#""title":"Gameplay vertical""#));
    }
}
