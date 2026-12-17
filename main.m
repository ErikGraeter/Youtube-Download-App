extern char **environ;
#include <stdlib.h>
#include <unistd.h>
#include <sys/wait.h>
#include <fcntl.h>
#include <signal.h>
#include <string.h>
#include <stdio.h>
#include <spawn.h>
typedef struct {double x,y,w,h;} Rect;
typedef struct {double w,h;} Size;
@interface NSObject
+ (id)alloc; + (id)new; -(id)init; -(void)release;
@end
@interface NSString:NSObject
+ (id)stringWithUTF8String:(const char*)s;
+ (id)stringWithFormat:(NSString*)fmt,...;
+ (id)stringWithContentsOfFile:(id)p encoding:(unsigned long)e error:(void*)err;
- (id)initWithData:(id)d encoding:(unsigned long)e;
- (id)stringByAppendingPathComponent:(id)s;
- (const char*)UTF8String;
- (_Bool)isEqualToString:(id)s;
@end
@interface NSUserDefaults:NSObject
+(id)standardUserDefaults; -(id)stringForKey:(id)key; -(void)setObject:(id)o forKey:(id)key;
@end
@interface NSString (Extra)
-(_Bool)hasPrefix:(id)p; -(id)substringFromIndex:(unsigned long)i; -(id)lastPathComponent;
@end
@interface NSArray:NSObject
+(id)arrayWithObject:(id)o;
@end
@interface NSJSONSerialization:NSObject
+(id)dataWithJSONObject:(id)o options:(long)n error:(void*)err;
@end
@interface NSBundle:NSObject
+(id)mainBundle; -(id)resourcePath;
@end
@interface NSApplication:NSObject
+(id)sharedApplication; -(_Bool)setActivationPolicy:(long)p; -(void)setMainMenu:(id)m;
-(void)run; -(void)activateIgnoringOtherApps:(_Bool)b; -(void)setDelegate:(id)d;
@end
@interface NSMenu:NSObject
-(id)initWithTitle:(id)t;
-(id)addItemWithTitle:(id)t action:(SEL)a keyEquivalent:(id)k;
-(void)setSubmenu:(id)m forItem:(id)i;
@end
@interface NSWindow:NSObject
-(id)initWithContentRect:(Rect)r styleMask:(unsigned long)m backing:(unsigned long)b defer:(_Bool)d;
-(void)setTitle:(id)s; -(void)setContentView:(id)v; -(void)center; -(void)makeKeyAndOrderFront:(id)s;
-(void)setContentMinSize:(Size)s; -(void)setReleasedWhenClosed:(_Bool)b;
@end
@interface NSPasteboard:NSObject
+(id)generalPasteboard; -(id)stringForType:(id)t;
@end
@interface NSWorkspace:NSObject
+(id)sharedWorkspace; -(_Bool)selectFile:(id)path inFileViewerRootedAtPath:(id)root; -(_Bool)openFile:(id)p;
@end
@interface NSTimer:NSObject
+(id)scheduledTimerWithTimeInterval:(double)t target:(id)o selector:(SEL)s userInfo:(id)i repeats:(_Bool)b;
@end
@interface WKWebViewConfiguration:NSObject
-(id)userContentController; -(void)addScriptMessageHandler:(id)o name:(id)n;
@end
@interface WKWebView:NSObject
-(id)initWithFrame:(Rect)r configuration:(id)c;
-(id)loadHTMLString:(id)s baseURL:(id)u;
-(void)evaluateJavaScript:(id)s completionHandler:(void*)h;
-(id)body;
@end
@interface Controller:NSObject @end
static WKWebView *view;
typedef struct {pid_t pid;int pipefd,killflag;char mem[65536];size_t len;} Job;
static Job jobs[3];
static int slot;
#define child jobs[slot].pid
#define fd jobs[slot].pipefd
#define stopping jobs[slot].killflag
#define buf jobs[slot].mem
#define used jobs[slot].len
static id resource(id file){return [[[NSBundle mainBundle]resourcePath]stringByAppendingPathComponent:file];}
static void emit(id line){
 if(!line)return;
 id data=[NSJSONSerialization dataWithJSONObject:[NSArray arrayWithObject:line] options:0 error:0];
 id json=[[NSString alloc]initWithData:data encoding:4];
 [view evaluateJavaScript:[NSString stringWithFormat:@"window.receive(%@[0])",json] completionHandler:0];
 [json release];
}
static void event(id line){if(line)emit([NSString stringWithFormat:@"%d|%@",slot,line]);}
static void stop(void){if(child){kill(-child,SIGKILL);stopping=1;}}
static void start(const char *arg){
 int p[2];if(pipe(p)){event(@"FAIL");return;}
 posix_spawnattr_t a;posix_spawnattr_init(&a);posix_spawnattr_setflags(&a,POSIX_SPAWN_SETPGROUP);posix_spawnattr_setpgroup(&a,0);
 posix_spawn_file_actions_t f;posix_spawn_file_actions_init(&f);
 posix_spawn_file_actions_adddup2(&f,p[1],1);posix_spawn_file_actions_adddup2(&f,p[1],2);
 posix_spawn_file_actions_addclose(&f,p[0]);posix_spawn_file_actions_addclose(&f,p[1]);
 char *argv[]={"/bin/bash",(char*)[resource(@"worker.sh") UTF8String],(char*)arg,0};
 pid_t pid=0;int err=posix_spawn(&pid,argv[0],&f,&a,argv,environ);
 posix_spawn_file_actions_destroy(&f);posix_spawnattr_destroy(&a);close(p[1]);
 if(err){close(p[0]);event(@"FAIL");return;}
 child=pid;fd=p[0];fcntl(fd,F_SETFL,O_NONBLOCK);used=stopping=0;
}
@implementation Controller
-(_Bool)applicationShouldTerminateAfterLastWindowClosed:(id)sender{return 1;}
-(void)applicationWillTerminate:(id)n{for(slot=0;slot<3;slot++)stop();}
-(void)userContentController:(id)c didReceiveScriptMessage:(id)m{
 NSString *s=[m body];
 id prefs=[NSUserDefaults standardUserDefaults];
 if([s isEqualToString:@"load"])emit([NSString stringWithFormat:@"HISTORY%@",[prefs stringForKey:@"history"]?:@"{}"]);
 else if([s hasPrefix:@"save:"])[prefs setObject:[s substringFromIndex:5] forKey:@"history"];
 else if([s hasPrefix:@"reveal:"]){
 id dir=[[NSString stringWithUTF8String:getenv("HOME")]stringByAppendingPathComponent:@"Downloads"];
 id file=[[s substringFromIndex:7]lastPathComponent];
 if(![[NSWorkspace sharedWorkspace]selectFile:[dir stringByAppendingPathComponent:file] inFileViewerRootedAtPath:@""])[[NSWorkspace sharedWorkspace]openFile:dir];
 }
 else if([s isEqualToString:@"paste"])emit([NSString stringWithFormat:@"PASTE%@",[[NSPasteboard generalPasteboard]stringForType:@"public.utf8-plain-text"]?:@""]);
 else if([s isEqualToString:@"folder"]){
 id home=[NSString stringWithUTF8String:getenv("HOME")];
 [[NSWorkspace sharedWorkspace]openFile:[home stringByAppendingPathComponent:@"Downloads"]];
 }else {
 const char *cmd=[s UTF8String];
 if(cmd && cmd[0]>='0' && cmd[0]<='2' && cmd[1]=='|'){
 slot=cmd[0]-'0';
 if(!strcmp(cmd+2,"stop"))stop();
 else if(!child)start(cmd+2);
 }
 }
}
-(void)tick:(id)t{
 for(slot=0;slot<3;slot++){
 if(!child)continue;
 int status=0,done=waitpid(child,&status,WNOHANG);
 char tmp[8192];ssize_t n;
 while((n=read(fd,tmp,sizeof tmp))>0)for(int i=0;i<n;i++){
 if(tmp[i]=='\n'||tmp[i]=='\r'){buf[used]=0;if(used&&!stopping)event([NSString stringWithUTF8String:buf]);used=0;}
 else if(used<sizeof(buf)-1)buf[used++]=tmp[i];
 }
 if(done){close(fd);child=0;event(stopping?@"STOP":status||done<0?@"FAIL":@"DONE");}}
}
@end
static id menu(id bar,id name){
 id item=[bar addItemWithTitle:name action:0 keyEquivalent:@""];
 id m=[[NSMenu alloc]initWithTitle:name];[bar setSubmenu:m forItem:item];return m;
}
int main(){@autoreleasepool{
 id app=[NSApplication sharedApplication];[app setActivationPolicy:0];
 id controller=[Controller new];[app setDelegate:controller];
 id bar=[NSMenu new];id mainMenu=menu(bar,@"Youtube Download");
 [mainMenu addItemWithTitle:@"Youtube Download beenden" action:@selector(terminate:) keyEquivalent:@"q"];
 id edit=menu(bar,@"Bearbeiten");
 [edit addItemWithTitle:@"Ausschneiden" action:@selector(cut:) keyEquivalent:@"x"];
 [edit addItemWithTitle:@"Kopieren" action:@selector(copy:) keyEquivalent:@"c"];
 [edit addItemWithTitle:@"Einsetzen" action:@selector(paste:) keyEquivalent:@"v"];
 [edit addItemWithTitle:@"Alles auswählen" action:@selector(selectAll:) keyEquivalent:@"a"];
 [menu(bar,@"Fenster") addItemWithTitle:@"Schließen" action:@selector(performClose:) keyEquivalent:@"w"];
 [app setMainMenu:bar];
 Rect r={0,0,1080,665};
 id w=[[NSWindow alloc]initWithContentRect:r styleMask:15 backing:2 defer:0];
 [w setTitle:@"Youtube Download"];[w setReleasedWhenClosed:0];[w setContentMinSize:(Size){800,475}];
 id config=[WKWebViewConfiguration new];[[config userContentController]addScriptMessageHandler:controller name:@"drop"];
 view=[[WKWebView alloc]initWithFrame:r configuration:config];
 [w setContentView:view];[view loadHTMLString:[NSString stringWithContentsOfFile:resource(@"index.html") encoding:4 error:0] baseURL:0];
 [w center];[w makeKeyAndOrderFront:0];[app activateIgnoringOtherApps:1];
 [NSTimer scheduledTimerWithTimeInterval:0.15 target:controller selector:@selector(tick:) userInfo:0 repeats:1];
 [app run];}return 0;}
