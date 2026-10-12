import Foundation
// Original Trainer vector artwork. Coordinate system: 200 × 440.
// Logical muscle identities are shared across visible paths and all views.
public struct AnatomyRegion: Identifiable, Sendable {
    public var id: String
    public var muscle: Muscle?
    public var path: String
    public var mirrored: Bool
    public init(_ id: String, _ muscle: Muscle?, _ path: String, mirrored: Bool = false) { self.id = id; self.muscle = muscle; self.path = path; self.mirrored = mirrored }
}
public enum Anatomy {
    public static func regions(view: String) -> [AnatomyRegion] {
        if view == "Side" {
            let armIDs = Set(["shoulder", "triceps", "biceps", "forearm", "hand"])
            return side.filter { !armIDs.contains($0.id) } + side.filter { armIDs.contains($0.id) }
        }
        let common: [AnatomyRegion] = [
            .init("silhouette", nil, "M 90 61 L 76 69 Q 55 71 48 90 L 39 137 L 29 175 L 22 218 L 35 225 L 47 196 L 60 159 L 62 179 Q 54 207 58 243 L 66 299 Q 61 338 68 374 L 71 409 L 87 409 L 91 365 L 92 307 L 98 238 L 100 222 L 102 238 L 108 307 L 109 365 L 113 409 L 129 409 L 132 374 Q 139 338 134 299 L 142 243 Q 146 207 138 179 L 140 159 L 153 196 L 165 225 L 178 218 L 171 175 L 161 137 L 152 90 Q 145 71 124 69 L 110 61 Z"),
            .init("head", nil, "M 86 12 Q 100 3 114 12 Q 124 23 118 42 L 109 54 L 109 68 L 91 68 L 91 54 Q 78 42 80 25 Q 80 16 86 12 Z"),
            .init("neck", .traps, "M 91 54 L 90 65 L 72 74 L 98 79 L 98 58 Z", mirrored: true),
            .init("hand", nil, "M 37 220 L 34 236 L 24 246 Q 20 249 20 244 L 26 232 L 17 238 Q 13 239 15 234 L 26 215 Z", mirrored: true),
            .init("foot", nil, "M 72 407 L 86 407 L 87 422 Q 82 431 61 429 Q 57 426 64 420 Z", mirrored: true)
        ]
        let front: [AnatomyRegion] = [
            .init("delt", .shoulders, "M 70 74 Q 56 75 52 91 L 47 109 Q 57 113 63 102 L 73 86 Z", mirrored: true),
            .init("pec", .chest, "M 97 80 Q 84 73 72 81 L 64 103 Q 77 119 96 109 Z", mirrored: true),
            .init("bicep", .biceps, "M 51 112 Q 60 112 63 105 L 62 127 Q 56 146 46 148 L 42 141 Z", mirrored: true),
            .init("forearm", .forearms, "M 43 148 Q 50 155 58 142 Q 56 170 44 194 L 36 219 L 27 215 Q 33 187 35 170 Z", mirrored: true),
            .init("oblique", .obliques, "M 65 115 L 77 124 L 79 170 L 91 191 Q 75 187 65 169 L 62 147 Z", mirrored: true),
            .init("abs1", .abs, "M 82 117 L 97 114 L 97 131 L 81 132 Z", mirrored: true),
            .init("abs2", .abs, "M 81 136 L 97 135 L 97 151 L 82 151 Z", mirrored: true),
            .init("abs3", .abs, "M 83 155 L 97 155 L 97 174 L 87 172 Z", mirrored: true),
            .init("abs4", .abs, "M 89 177 L 97 179 L 97 195 L 91 191 Z", mirrored: true),
            .init("quadOuter", .quads, "M 65 183 Q 56 213 61 248 L 67 285 Q 78 298 81 280 L 78 222 Z", mirrored: true),
            .init("quadInner", .quads, "M 70 190 L 97 203 L 91 258 Q 92 284 83 294 L 80 268 L 82 230 Z", mirrored: true),
            .init("knee", nil, "M 69 296 Q 78 289 87 297 L 86 310 Q 76 315 70 306 Z", mirrored: true),
            .init("calf", .calves, "M 68 313 Q 61 337 68 366 L 73 404 L 86 403 L 87 367 L 87 316 L 80 328 L 78 389 L 75 340 Z", mirrored: true)
        ]
        let back: [AnatomyRegion] = [
            .init("trap", .traps, "M 98 65 L 91 65 L 70 77 L 80 107 L 98 128 Z", mirrored: true),
            .init("rearDelt", .shoulders, "M 68 78 Q 54 76 50 96 L 47 111 L 62 109 L 76 93 Z", mirrored: true),
            .init("tricep", .triceps, "M 49 116 L 61 110 Q 65 128 57 145 L 45 153 L 41 143 Z", mirrored: true),
            .init("forearm", .forearms, "M 42 157 L 55 150 Q 53 177 40 204 L 35 219 L 27 215 L 34 176 Z", mirrored: true),
            .init("lat", .lats, "M 65 107 L 77 112 L 96 135 L 93 176 Q 77 166 67 153 Z", mirrored: true),
            .init("lumbar", .lowerBack, "M 98 138 L 95 178 L 78 184 L 91 161 Z", mirrored: true),
            .init("glute", .glutes, "M 70 174 Q 81 179 97 188 L 97 221 Q 80 234 63 222 Q 61 197 70 174 Z", mirrored: true),
            .init("hamstring", .hamstrings, "M 64 228 Q 78 238 96 227 L 90 279 L 85 295 L 76 279 L 69 295 Q 62 265 64 228 Z", mirrored: true),
            .init("knee", nil, "M 69 298 L 85 298 L 86 310 L 71 310 Z", mirrored: true),
            .init("calf", .calves, "M 71 314 Q 60 334 67 359 L 76 371 L 73 405 L 85 405 L 84 371 Q 96 341 86 314 L 79 329 Z", mirrored: true)
        ]
        return common + (view == "Back" ? back : front)
    }
    static let side: [AnatomyRegion] = [
        .init("head", nil, "M 98 12 Q 119 9 121 27 L 130 34 L 121 39 L 121 49 L 107 52 L 106 68 L 89 70 L 94 49 Q 82 34 88 19 Z"),
        .init("neck", .traps, "M 91 55 L 88 68 L 76 78 L 103 82 L 104 59 Z"),
        .init("chest", .chest, "M 104 78 Q 125 83 126 104 L 114 121 L 103 112 Z"),
        .init("shoulder", .shoulders, "M 88 76 Q 70 77 72 102 L 86 114 L 102 99 Q 105 83 88 76 Z"),
        .init("triceps", .triceps, "M 75 107 L 85 118 L 85 148 L 72 162 L 66 145 Z"),
        .init("biceps", .biceps, "M 90 111 L 101 103 L 100 135 L 89 154 L 86 144 Z"),
        .init("forearm", .forearms, "M 72 166 L 90 154 L 87 184 L 82 222 L 71 225 L 68 193 Z"),
        .init("hand", nil, "M 71 230 L 82 226 L 83 243 L 78 255 Q 74 260 72 252 L 69 246 Z"),
        .init("lats", .lats, "M 73 107 Q 65 133 69 163 L 80 179 L 87 147 L 87 116 Z"),
        .init("abs", .abs, "M 114 124 L 121 119 L 119 157 L 110 185 L 106 160 Z"),
        .init("obliques", .obliques, "M 102 141 L 111 128 L 104 167 L 108 188 L 91 190 L 88 173 Z"),
        .init("glute", .glutes, "M 79 181 Q 63 190 65 217 Q 70 233 92 229 L 102 211 L 96 193 Z"),
        .init("quads", .quads, "M 102 202 Q 119 234 112 267 L 105 301 L 93 298 L 96 257 L 88 236 Z"),
        .init("hamstrings", .hamstrings, "M 67 231 L 86 236 L 92 265 L 87 299 L 76 292 L 70 260 Z"),
        .init("knee", nil, "M 90 306 L 104 305 L 104 316 L 90 320 Z"),
        .init("calves", .calves, "M 80 305 L 88 320 L 101 322 L 98 355 L 88 389 L 89 408 L 77 408 L 78 374 Q 67 341 80 305 Z"),
        .init("foot", nil, "M 77 412 L 89 411 L 98 420 L 115 424 Q 125 433 108 434 L 76 433 Z")
    ]
}
