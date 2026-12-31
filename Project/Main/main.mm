#import <UIKit/UIKit.h>
#import <Metal/Metal.h>
#import <MetalKit/MetalKit.h>
#include "../ImGui/imgui.h"
#include "../ImGui/backends/imgui_impl_metal.h"

// iCodeX DyLib + Dear ImGui floating overlay.
// Inject iCodeX.dylib: tap the orange X button to
// show/hide the real Dear ImGui menu (Metal).

@interface iCodeXOverlay : NSObject <MTKViewDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) MTKView *metalView;
@property (nonatomic, strong) UIButton *toggle;
@property (nonatomic, strong) id<MTLDevice> device;
@property (nonatomic, strong) id<MTLCommandQueue> queue;
@property (nonatomic) BOOL menuVisible;
@end

@implementation iCodeXOverlay
- (instancetype)init {
    self = [super init];
    if (self) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self setup];
        });
    }
    return self;
}
- (void)setup {
    UIWindowScene *scene = nil;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:UIWindowScene.class]) {
            scene = (UIWindowScene *)s;
            break;
        }
    }
    if (!scene) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ [self setup]; });
        return;
    }
    self.device = MTLCreateSystemDefaultDevice();
    self.queue = [self.device newCommandQueue];
    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGuiIO &io = ImGui::GetIO();
    io.IniFilename = nullptr;
    ImGui::StyleColorsDark();
    ImGui_ImplMetal_Init(self.device);

    self.window = [[UIWindow alloc] initWithWindowScene:scene];
    self.window.windowLevel = UIWindowLevelAlert + 1;
    self.window.backgroundColor = UIColor.clearColor;
    UIViewController *root = [UIViewController new];
    root.view.backgroundColor = UIColor.clearColor;
    self.window.rootViewController = root;
    self.window.hidden = NO;

    self.metalView = [[MTKView alloc] initWithFrame:root.view.bounds
                                             device:self.device];
    self.metalView.delegate = self;
    self.metalView.clearColor = MTLClearColorMake(0, 0, 0, 0);
    self.metalView.backgroundColor = UIColor.clearColor;
    self.metalView.opaque = NO;
    self.metalView.userInteractionEnabled = NO;
    self.metalView.autoresizingMask =
        UIViewAutoresizingFlexibleWidth |
        UIViewAutoresizingFlexibleHeight;
    [root.view addSubview:self.metalView];

    self.toggle = [UIButton buttonWithType:UIButtonTypeSystem];
    self.toggle.frame = CGRectMake(24, 120, 56, 56);
    self.toggle.layer.cornerRadius = 28;
    self.toggle.backgroundColor = UIColor.systemOrangeColor;
    [self.toggle setTitle:@"X" forState:UIControlStateNormal];
    [self.toggle setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    self.toggle.titleLabel.font = [UIFont boldSystemFontOfSize:24];
    [self.toggle addTarget:self action:@selector(toggleMenu)
          forControlEvents:UIControlEventTouchUpInside];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(drag:)];
    [self.toggle addGestureRecognizer:pan];
    [root.view addSubview:self.toggle];
}
- (void)toggleMenu {
    self.menuVisible = !self.menuVisible;
    self.metalView.userInteractionEnabled = self.menuVisible;
}
- (void)drag:(UIPanGestureRecognizer *)g {
    CGPoint move = [g translationInView:self.toggle.superview];
    self.toggle.center = CGPointMake(self.toggle.center.x + move.x,
                                     self.toggle.center.y + move.y);
    [g setTranslation:CGPointMake(0, 0)
               inView:self.toggle.superview];
}
- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {}
- (void)drawInMTKView:(MTKView *)view {
    if (!self.menuVisible) return;
    ImGuiIO &io = ImGui::GetIO();
    io.DisplaySize = ImVec2(view.bounds.size.width,
                            view.bounds.size.height);
    CGFloat scale = view.window.screen.scale ?: 2.0;
    io.DisplayFramebufferScale = ImVec2(scale, scale);
    id<MTLCommandBuffer> buffer = [self.queue commandBuffer];
    MTLRenderPassDescriptor *pass = view.currentRenderPassDescriptor;
    if (!pass) return;
    ImGui_ImplMetal_NewFrame(pass);
    ImGui::NewFrame();
    ImGui::SetNextWindowPos(ImVec2(24, 190), ImGuiCond_FirstUseEver);
    ImGui::SetNextWindowSize(ImVec2(280, 300), ImGuiCond_FirstUseEver);
    ImGui::Begin("iCodeX Menu");
    ImGui::Text(L("Dear ImGui test menu"));
    static bool testToggle = false;
    ImGui::Checkbox("Test Toggle", &testToggle);
    static float testSlider = 0.5f;
    ImGui::SliderFloat("Test Slider", &testSlider, 0.0f, 1.0f);
    if (ImGui::Button(L("Join Telegram Official"))) {
        [UIApplication.sharedApplication
            openURL:[NSURL URLWithString:@"https://t.me/+bgrawbGwm100ODZl"]
            options:@{} completionHandler:nil];
    }
    ImGui::End();
    ImGui::Render();
    id<MTLRenderCommandEncoder> encoder =
        [buffer renderCommandEncoderWithDescriptor:pass];
    ImGui_ImplMetal_RenderDrawData(ImGui::GetDrawData(),
                                   buffer, encoder);
    [encoder endEncoding];
    [buffer presentDrawable:view.currentDrawable];
    [buffer commit];
}
@end

static iCodeXOverlay *overlay;
__attribute__((constructor))
static void init() {
    overlay = [iCodeXOverlay new];
    NSLog(@"[iCodeX] dylib loaded");
}