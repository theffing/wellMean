import Foundation
import CSDL2
import CSDL2_ttf

// Simple todo item model
struct TodoItem: Codable {
    var id: UUID
    var title: String
    var isDone: Bool

    init(title: String) {
        self.id = UUID()
        self.title = title
        self.isDone = false
    }
}

final class TodoStore {
    private(set) var items: [TodoItem] = []
    private let saveURL: URL

    init() {
        let fm = FileManager.default
        let base = fm.homeDirectoryForCurrentUser
        let dir = base.appendingPathComponent(".local/share/wellMean", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        saveURL = dir.appendingPathComponent("todos.json")
        load()
    }

    func add(_ title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.insert(TodoItem(title: trimmed), at: 0)
        save()
    }

    func remove(at index: Int) {
        guard items.indices.contains(index) else { return }
        items.remove(at: index)
        save()
    }

    func toggle(at index: Int) {
        guard items.indices.contains(index) else { return }
        items[index].isDone.toggle()
        save()
    }

    func move(from: Int, to: Int) {
        guard from != to, items.indices.contains(from), items.indices.contains(to) || to == items.count else { return }
        let item = items.remove(at: from)
        items.insert(item, at: to)
        save()
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(items)
            try data.write(to: saveURL)
        } catch {
            print("Failed saving todos:", error)
        }
    }

    private func load() {
        do {
            let data = try Data(contentsOf: saveURL)
            items = try JSONDecoder().decode([TodoItem].self, from: data)
        } catch {
            // seed
            items = [TodoItem(title: "Welcome — press 'a' to add a todo")]
        }
    }
}

// --- SDL / TTF helpers ---
func sdlInit() -> Bool {
    if SDL_Init(SDL_INIT_VIDEO) != 0 {
        if let err = String(validatingUTF8: SDL_GetError()) {
            fputs("SDL_Init error: \(err)\n", stderr)
        }
        return false
    }
    if TTF_Init() != 0 {
        if let err = String(validatingUTF8: TTF_GetError()) {
            fputs("TTF_Init error: \(err)\n", stderr)
        }
        return false
    }
    return true
}

func sdlQuit() {
    TTF_Quit()
    SDL_Quit()
}

// Convenience to create C string
func cstr(_ s: String) -> UnsafePointer<CChar>? {
    return (s as NSString).utf8String
}

// Render text to texture
func textureFromText(renderer: UnsafeMutablePointer<SDL_Renderer>!, font: OpaquePointer!, text: String, color: SDL_Color) -> (UnsafeMutablePointer<SDL_Texture>!, Int32, Int32)? {
    guard let cs = cstr(text) else { return nil }
    guard let surface = TTF_RenderUTF8_Blended(font, cs, color) else { return nil }
    defer { SDL_FreeSurface(surface) }
    let tex = SDL_CreateTextureFromSurface(renderer, surface)
    if tex == nil { return nil }
    let w = surface.pointee.w
    let h = surface.pointee.h
    return (tex, w, h)
}

// --- Main app ---
let store = TodoStore()

let winW: Int32 = 640
let winH: Int32 = 480

if !sdlInit() {
    exit(1)
}

defer { sdlQuit() }

guard let window = SDL_CreateWindow("wellMean - SDL Todo", Int32(SDL_WINDOWPOS_CENTERED), Int32(SDL_WINDOWPOS_CENTERED), winW, winH, SDL_WindowFlags(SDL_WINDOW_SHOWN.rawValue)) else {
    fputs("Failed to create window\n", stderr)
    exit(1)
}
defer { SDL_DestroyWindow(window) }

guard let renderer = SDL_CreateRenderer(window, -1, SDL_RendererFlags(SDL_RENDERER_ACCELERATED.rawValue)) else {
    fputs("Failed to create renderer\n", stderr)
    exit(1)
}
defer { SDL_DestroyRenderer(renderer) }

// Load a font. Common path on Linux; user can change if missing.
let fontPaths = [
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf"
]

var font: OpaquePointer! = nil
for p in fontPaths {
    if FileManager.default.fileExists(atPath: p) {
        font = TTF_OpenFont(cstr(p), 16)
        if font != nil { break }
    }
}
if font == nil {
    fputs("Warning: No system TTF font found. Text rendering may fail.\n", stderr)
}
defer { if font != nil { TTF_CloseFont(font) } }

var running = true
var selected = 0
var typing = false
var inputBuffer = ""

var mouseX: Int32 = 0
var mouseY: Int32 = 0

let white = SDL_Color(r: 255, g: 255, b: 255, a: 255)
let gray = SDL_Color(r: 200, g: 200, b: 200, a: 255)
let black = SDL_Color(r: 0, g: 0, b: 0, a: 255)
let green = SDL_Color(r: 50, g: 200, b: 50, a: 255)
let buttonBg = SDL_Color(r: 45, g: 45, b: 48, a: 255)
let buttonHoverBg = SDL_Color(r: 70, g: 70, b: 75, a: 255)

while running {
    var event = SDL_Event()
    while SDL_PollEvent(&event) != 0 {
        switch event.type {
        case SDL_QUIT.rawValue:
            running = false
        case SDL_KEYDOWN.rawValue:
            let key = event.key.keysym.sym
            if typing {
                if key == SDLK_RETURN {
                    if !inputBuffer.isEmpty { store.add(inputBuffer) }
                    inputBuffer = ""
                    typing = false
                    SDL_StopTextInput()
                } else if key == SDLK_BACKSPACE {
                    if !inputBuffer.isEmpty { inputBuffer.removeLast() }
                } else if key == SDLK_ESCAPE {
                    typing = false
                    inputBuffer = ""
                    SDL_StopTextInput()
                }
            } else {
                switch key {
                case SDLK_q:
                    running = false
                case SDLK_DOWN:
                    if !store.items.isEmpty { selected = min(selected + 1, store.items.count - 1) }
                case SDLK_UP:
                    if !store.items.isEmpty { selected = max(selected - 1, 0) }
                case SDLK_SPACE:
                    store.toggle(at: selected)
                case SDLK_a:
                    typing = true
                    inputBuffer = ""
                    SDL_StartTextInput()
                case SDLK_d:
                    store.remove(at: selected)
                    if selected >= store.items.count { selected = max(0, store.items.count - 1) }
                default:
                    break
                }
            }
        case SDL_MOUSEMOTION.rawValue:
            mouseX = event.motion.x
            mouseY = event.motion.y
        case SDL_MOUSEBUTTONDOWN.rawValue:
            let bx = event.button.x
            let by = event.button.y
            // check buttons area (bottom)
            let btnH: Int32 = 32
            let padding: Int32 = 8
            let btnW: Int32 = 90
            let spacing: Int32 = 12
            let baseY = winH - btnH - padding
            let startX: Int32 = 8
            func inRect(_ x: Int32, _ y: Int32, _ w: Int32, _ h: Int32) -> Bool {
                return bx >= x && bx <= x + w && by >= y && by <= y + h
            }
            // Add
            if inRect(startX, baseY, btnW, btnH) {
                typing = true
                inputBuffer = ""
                SDL_StartTextInput()
            }
            // Toggle
            else if inRect(startX + (btnW + spacing), baseY, btnW, btnH) {
                store.toggle(at: selected)
            }
            // Delete
            else if inRect(startX + 2*(btnW + spacing), baseY, btnW, btnH) {
                store.remove(at: selected)
                if selected >= store.items.count { selected = max(0, store.items.count - 1) }
            }
            // Quit
            else if inRect(startX + 3*(btnW + spacing), baseY, btnW, btnH) {
                running = false
            }
            // click on list: compute clicked item index
            else {
                let listTop: Int32 = 40
                let lineHeight: Int32 = 22
                if by >= listTop {
                    let idx = Int((by - listTop) / lineHeight)
                    if idx >= 0 && idx < store.items.count {
                        selected = idx
                    }
                }
            }
        case SDL_TEXTINPUT.rawValue:
            if typing {
                if let txt = String(validatingUTF8: event.text.text) {
                    inputBuffer += txt
                }
            }
        default:
            break
        }
    }

    // render
    SDL_SetRenderDrawColor(renderer, 30, 30, 30, 255)
    SDL_RenderClear(renderer)

    // header
    if let (hdrTex, hw, hh) = (font != nil) ? textureFromText(renderer: renderer, font: font, text: "wellMean — 'a' add, Space toggle, 'd' delete, q quit", color: gray) : nil {
        SDL_Rect(x: 8, y: 8, w: hw, h: hh).withUnsafePointer { SDL_RenderCopy(renderer, hdrTex, nil, $0) }
        SDL_DestroyTexture(hdrTex)
    }

    // list
    var y: Int32 = 40
    let lineHeight: Int32 = 22
    for (i, item) in store.items.enumerated() {
        let isSelected = (i == selected)
        // background for selected
        if isSelected {
            SDL_SetRenderDrawColor(renderer, 60, 60, 120, 255)
            SDL_Rect(x: 6, y: y - 2, w: winW - 12, h: lineHeight + 4).withUnsafePointer { SDL_RenderFillRect(renderer, $0) }
        }

        // checkbox
        let checkboxX: Int32 = 12
        let checkboxY = y
        if item.isDone {
            SDL_SetRenderDrawColor(renderer, 50, 200, 50, 255)
            SDL_Rect(x: checkboxX, y: checkboxY, w: 14, h: 14).withUnsafePointer { SDL_RenderFillRect(renderer, $0) }
        } else {
            SDL_SetRenderDrawColor(renderer, 180, 180, 180, 255)
            SDL_Rect(x: checkboxX, y: checkboxY, w: 14, h: 14).withUnsafePointer { SDL_RenderDrawRect(renderer, $0) }
        }

        // text
        let textX = checkboxX + 20
        if let (tex, tw, th) = (font != nil) ? textureFromText(renderer: renderer, font: font, text: item.title, color: white) : nil {
            var dst = SDL_Rect(x: textX, y: y - 2, w: tw, h: th)
            dst.withUnsafePointer { SDL_RenderCopy(renderer, tex, nil, $0) }
            SDL_DestroyTexture(tex)
        }

        y += lineHeight
    }

    // input area
    if typing {
        if let (itTex, iw, ih) = (font != nil) ? textureFromText(renderer: renderer, font: font, text: "> \(inputBuffer)", color: green) : nil {
            SDL_Rect(x: 8, y: winH - 32, w: iw, h: ih).withUnsafePointer { SDL_RenderCopy(renderer, itTex, nil, $0) }
            SDL_DestroyTexture(itTex)
        }
    }

    // draw buttons along bottom
    do {
        let btnH: Int32 = 32
        let padding: Int32 = 8
        let btnW: Int32 = 90
        let spacing: Int32 = 12
        let baseY = winH - btnH - padding
        let startX: Int32 = 8
        let labels = ["Add", "Toggle", "Delete", "Quit"]
        for i in 0..<labels.count {
            let x = startX + Int32(i) * (btnW + spacing)
            let hover = mouseX >= x && mouseX <= x + btnW && mouseY >= baseY && mouseY <= baseY + btnH
            // background
            if hover {
                SDL_SetRenderDrawColor(renderer, buttonHoverBg.r, buttonHoverBg.g, buttonHoverBg.b, buttonHoverBg.a)
            } else {
                SDL_SetRenderDrawColor(renderer, buttonBg.r, buttonBg.g, buttonBg.b, buttonBg.a)
            }
            SDL_Rect(x: x, y: baseY, w: btnW, h: btnH).withUnsafePointer { SDL_RenderFillRect(renderer, $0) }
            // border
            SDL_SetRenderDrawColor(renderer, 100, 100, 100, 255)
            SDL_Rect(x: x, y: baseY, w: btnW, h: btnH).withUnsafePointer { SDL_RenderDrawRect(renderer, $0) }

            if let (tex, tw, th) = (font != nil) ? textureFromText(renderer: renderer, font: font, text: labels[i], color: white) : nil {
                // center text in button
                let tx = x + (btnW - tw) / 2
                let ty = baseY + (btnH - th) / 2
                SDL_Rect(x: tx, y: ty, w: tw, h: th).withUnsafePointer { SDL_RenderCopy(renderer, tex, nil, $0) }
                SDL_DestroyTexture(tex)
            }
        }
    }

    SDL_RenderPresent(renderer)

    SDL_Delay(16)
}

// helpers for SDL_Rect bridging
extension SDL_Rect {
    init(x: Int32, y: Int32, w: Int32, h: Int32) {
        self.init()
        self.x = x
        self.y = y
        self.w = w
        self.h = h
    }
    func withUnsafePointer<Result>(_ body: (UnsafePointer<SDL_Rect>) -> Result) -> Result {
        var copy = self
        return withUnsafePointer(to: &copy) { body($0) }
    }
}

