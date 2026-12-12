import Foundation
import RealityKit
import UIKit

/// 白色点阵地面（约 2.5m 半径，黑底白点），用于 floor 场景与非 Duo 外屏场景。
@MainActor
public enum DottedGroundFactory {
    public static func make() -> ModelEntity {
        let plane = ModelEntity(mesh: .generatePlane(width: 5.0, depth: 5.0))
        if let texture = texture() {
            var material = UnlitMaterial()
            material.color = UnlitMaterial.BaseColor(tint: .white, texture: .init(texture))
            plane.model?.materials = [material]
        }
        return plane
    }

    private static func texture() -> TextureResource? {
        let resolution = 512
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: resolution, height: resolution))
        let image = renderer.image { ctx in
            UIColor.black.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: resolution, height: resolution))
            UIColor.white.setFill()
            let dots = 96
            let spacing = CGFloat(resolution) / CGFloat(dots)
            let radius: CGFloat = 1.5
            var y = spacing / 2
            while y < CGFloat(resolution) {
                var x = spacing / 2
                while x < CGFloat(resolution) {
                    ctx.cgContext.fillEllipse(in: CGRect(x: x - radius, y: y - radius,
                                                         width: radius * 2, height: radius * 2))
                    x += spacing
                }
                y += spacing
            }
        }
        guard let cg = image.cgImage else { return nil }
        return try? TextureResource.generate(from: cg, options: .init(semantic: .color))
    }
}
