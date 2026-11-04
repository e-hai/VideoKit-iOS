import SwiftUI
#if canImport(UIKit)
import UIKit

/// 竖滑分页视图控制器 (VerticalPagerView)
/// 基于 UIPageViewController(navigationOrientation: .vertical) 实现真正抖音/快手级上下竖滑交互
public struct VerticalPagerView<Element, Content: View>: UIViewControllerRepresentable {
    public let data: [Element]
    @Binding public var currentIndex: Int
    public let onPageSettled: ((Int) -> Void)?
    public let content: (Int, Element) -> Content
    
    public init(
        data: [Element],
        currentIndex: Binding<Int>,
        onPageSettled: ((Int) -> Void)? = nil,
        @ViewBuilder content: @escaping (Int, Element) -> Content
    ) {
        self.data = data
        self._currentIndex = currentIndex
        self.onPageSettled = onPageSettled
        self.content = content
    }
    
    public func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    public func makeUIViewController(context: Context) -> UIPageViewController {
        let pvc = UIPageViewController(
            transitionStyle: .scroll,
            navigationOrientation: .vertical,
            options: [UIPageViewController.OptionsKey.interPageSpacing: 0]
        )
        pvc.dataSource = context.coordinator
        pvc.delegate = context.coordinator
        
        if data.indices.contains(currentIndex) {
            let initialVC = context.coordinator.viewController(at: currentIndex)
            pvc.setViewControllers([initialVC], direction: .forward, animated: false)
        }
        
        return pvc
    }
    
    public func updateUIViewController(_ uiViewController: UIPageViewController, context: Context) {
        context.coordinator.parent = self
        // 若外部显式改变了 currentIndex，且与当前不同，则更新页面
        if let currentVC = uiViewController.viewControllers?.first as? HostingController,
           currentVC.index != currentIndex,
           data.indices.contains(currentIndex) {
            let direction: UIPageViewController.NavigationDirection = currentIndex > currentVC.index ? .forward : .reverse
            let targetVC = context.coordinator.viewController(at: currentIndex)
            uiViewController.setViewControllers([targetVC], direction: direction, animated: true)
        }
    }
    
    public class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: VerticalPagerView
        
        init(_ parent: VerticalPagerView) {
            self.parent = parent
        }
        
        func viewController(at index: Int) -> UIViewController {
            let element = parent.data[index]
            let view = parent.content(index, element)
            let hc = HostingController(rootView: AnyView(view), index: index)
            return hc
        }
        
        public func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerBefore viewController: UIViewController
        ) -> UIViewController? {
            guard let hc = viewController as? HostingController else { return nil }
            let prevIndex = hc.index - 1
            guard parent.data.indices.contains(prevIndex) else { return nil }
            return self.viewController(at: prevIndex)
        }
        
        public func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerAfter viewController: UIViewController
        ) -> UIViewController? {
            guard let hc = viewController as? HostingController else { return nil }
            let nextIndex = hc.index + 1
            guard parent.data.indices.contains(nextIndex) else { return nil }
            return self.viewController(at: nextIndex)
        }
        
        public func pageViewController(
            _ pageViewController: UIPageViewController,
            didFinishAnimating finished: Bool,
            previousViewControllers: [UIViewController],
            transitionCompleted completed: Bool
        ) {
            guard completed,
                  let currentVC = pageViewController.viewControllers?.first as? HostingController else {
                return
            }
            let settledIndex = currentVC.index
            parent.currentIndex = settledIndex
            parent.onPageSettled?(settledIndex)
        }
    }
    
    public class HostingController: UIHostingController<AnyView> {
        public let index: Int
        
        public init(rootView: AnyView, index: Int) {
            self.index = index
            super.init(rootView: rootView)
            view.backgroundColor = .black
        }
        
        @objc required dynamic init?(coder aDecoder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }
}
#endif
