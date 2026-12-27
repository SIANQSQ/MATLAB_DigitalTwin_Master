function fig = MATLAB_DigitalTwin_Master(varargin)

% ---------- Palette: neutral grays, one accent, data colours only ----------
P.bg      = [0.937 0.941 0.949];   % window
P.card    = [1.000 1.000 1.000];   % panels
P.stripe  = [0.976 0.978 0.982];   % table zebra
P.canvas  = [0.957 0.961 0.969];   % 3D canvas
P.border  = [0.855 0.863 0.878];
P.text    = [0.122 0.137 0.161];
P.subtext = [0.345 0.373 0.416];
P.muted   = [0.533 0.557 0.596];
P.accent  = [0.114 0.329 0.690];   % primary actions
P.white   = [1 1 1];
P.blue    = [0.165 0.408 0.784];   % UAV
P.green   = [0.039 0.537 0.443];   % UGV
P.orange  = [0.851 0.471 0.094];   % simulated link / warning
P.red     = [0.788 0.208 0.231];
font      = 'Microsoft YaHei UI';

% Ground plate is 8 by 8 metres, centred on the scene origin.
S.x = [-4 4]; S.y = [-4 4]; S.z = [0 3];
uavModelScale = 0.13;
roverModelScale = 0.12;
currentMode = 'demo';
replayActive = false;
cameraManual = false;
sceneDrag = [];

fig = uifigure('Name','空地协同数字孪生  MATLAB大作业', ...
    'Position',[20 30 1680 960], 'Color',P.bg, 'Resize','on');
try, fig.Theme = 'light'; catch, end
fig.CloseRequestFcn = @closeApp;
try, fig.WindowState='maximized'; catch, end

root = uigridlayout(fig,[2 1]);
root.RowHeight = {50,'1x'};
root.Padding = [10 10 10 10];
root.RowSpacing = 10;
root.BackgroundColor = P.bg;

% ---------- Title bar ----------
headerCard = cardPanel(root,P.card);
header = uigridlayout(headerCard,[1 10]);
header.ColumnWidth = {'1x',78,1,78,1,78,1,92,1,92};
header.Padding = [16 6 16 6];
header.ColumnSpacing = 14;
header.BackgroundColor = P.card;
brand = uigridlayout(header,[1 2]);
brand.ColumnWidth = {'fit','1x'}; brand.ColumnSpacing = 12;
brand.Padding = [0 0 0 0]; brand.BackgroundColor = P.card;
label(brand,'空地协同数字孪生 MATLAB大作业',16,P.text,'bold');
brandSub = label(brand,'MATLAB_DigitalTwin_Master',11,P.muted,'normal');
brandSub.VerticalAlignment = 'center';

onlineText = stat(header,'在线','00');   vdivider(header);
uavText    = stat(header,'无人机','00'); vdivider(header);
ugvText    = stat(header,'无人车','00'); vdivider(header);
rateText   = stat(header,'刷新率','0.0 Hz'); vdivider(header);
runText    = stat(header,'状态','演示');
runText.FontColor = P.orange;

% ---------- Workspace ----------
main = uigridlayout(root,[1 3]);
main.ColumnWidth = {236,'1x',280};
main.Padding = [0 0 0 0]; main.ColumnSpacing = 10;
main.BackgroundColor = P.bg;

% Left: device list and telemetry.
left = section(main,'设备');
localRows = {26,20,'1x',22,176,42,0};
left.RowHeight = localRows;
sourceLamp = label(left,'●  演示数据源 · 正常',11,P.green,'normal');
deviceList = uitable(left,'Data',cell(0,3),'ColumnName',{'设备','类型','状态'}, ...
    'ColumnWidth',{'1x',62,54},'ColumnEditable',[false false false], ...
    'RowName',[],'FontName',font,'FontSize',11, ...
    'BackgroundColor',[P.card;P.stripe], 'CellSelectionCallback',@showSelected);
resetTableStyle(deviceList);
label(left,'当前选中',12,P.text,'bold');
telemetry = uitable(left,'Data',cell(6,2),'ColumnName',{'参数','数值'}, ...
    'ColumnWidth',{70,'1x'},'RowName',[], 'FontSize',11,...
    'FontName',font,'BackgroundColor',[P.card;P.stripe]);
resetTableStyle(telemetry);
initTelemetryStyle(telemetry);
deviceHint = label(left,'自动发现 UDP 节点，2 s 无数据判为离线',10,P.muted,'normal');
deviceHint.WordWrap = 'on';

originPanel = uipanel(left,'Visible','off','BorderType','none','BackgroundColor',P.card);
originPanel.Layout.Row = 7;
originEditor = uigridlayout(originPanel,[5 1]);
originEditor.RowHeight = {18,44,26,28,28};
originEditor.Padding = [0 1 0 0];
originEditor.RowSpacing = 4;
originEditor.BackgroundColor = P.card;
originTitle = label(originEditor,'设备原点',11,P.text,'bold');
originGrid = uigridlayout(originEditor,[2 3]);
originGrid.RowHeight = {14,26};
originGrid.ColumnWidth = {'1x','1x','1x'};
originGrid.RowSpacing = 2;
originGrid.ColumnSpacing = 6;
originGrid.Padding = [0 0 0 0];
originGrid.BackgroundColor = P.card;
originFields = gobjects(1,3);
originCaptions = {'X (m)','Y (m)','Z (m)'};
for column=1:3
    fieldCaption(originGrid,originCaptions{column},1,column);
    originFields(column) = uieditfield(originGrid,'numeric','Value',0,...
        'FontName',font,'FontSize',11,'Enable','off');
    originFields(column).Layout.Row = 2;
    originFields(column).Layout.Column = column;
end
originBasis = uidropdown(originEditor,'Items',{'基准：设备坐标 (0,0,0)','基准：MATLAB 收到的首帧'},...
    'ItemsData',{'device','first'},'Value','device','Enable','off','FontName',font,...
    'Tooltip','输入基准点在统一坐标系中的 X、Y、Z（米）');
originActions = uigridlayout(originEditor,[1 2]);
originActions.ColumnWidth = {'1x','1x'};
originActions.Padding = [0 0 0 0];
originActions.ColumnSpacing = 6;
originActions.BackgroundColor = P.card;
applyOriginBtn = uibutton(originActions,'Text','应用原点','Enable','off',...
    'FontName',font,'BackgroundColor',P.accent,'FontColor',P.white,'ButtonPushedFcn',@applyWorldOrigin);
clearOriginBtn = uibutton(originActions,'Text','清除原点','Enable','off',...
    'FontName',font,'BackgroundColor',P.card,'ButtonPushedFcn',@clearWorldOrigin);
liveCoordView = uidropdown(originEditor,'Items',{'单设备局部视图','已标定设备统一视图'},...
    'ItemsData',{'local','world'},'Value','local','FontName',font,'ValueChangedFcn',@changeLiveCoordView);

% Center: 3D scene.
center = section(main,'三维场景');
center.RowHeight = {26,'1x',28};
sceneGrid = uigridlayout(center,[1 1]);
sceneGrid.Padding = [0 0 0 0];
sceneGrid.BackgroundColor = P.canvas;
ax = uiaxes(sceneGrid,'Color',P.canvas,'BackgroundColor',P.canvas, ...
    'FontName',font,'FontSize',9);
hold(ax,'on');
ax.XLim=S.x; ax.YLim=S.y; ax.ZLim=S.z;
ax.DataAspectRatio=[1 1 1]; ax.Projection='perspective';
ax.Visible='off';
ax.Interactions=[];
try, ax.Toolbar.Visible='off'; catch, end
floorPlate = drawWorkspace();
fitDefaultCamera();

sceneBar = uigridlayout(center,[1 9]);
sceneBar.ColumnWidth = {'fit','fit','fit','fit','1x',102,30,30,48};
sceneBar.Padding=[2 0 0 0]; sceneBar.ColumnSpacing = 8;
sceneBar.BackgroundColor=P.card;
label(sceneBar,'━  无人机',10,P.blue,'normal');
label(sceneBar,'━  无人车',10,P.green,'normal');
sceneModeText=label(sceneBar,'╍  跟随连线',10,P.orange,'normal');
label(sceneBar,'┆  高度投影',10,P.muted,'normal');
rangeText = label(sceneBar,sprintf('场地  %g × %g m',diff(S.x),diff(S.y)),10,P.muted,'normal');
rangeText.HorizontalAlignment = 'right';
cameraDragMode = uidropdown(sceneBar,'Items',{'拖动平移','拖动旋转'},...
    'ItemsData',{'pan','orbit'},'Value','pan','FontName',font,'FontSize',11,...
    'Tooltip','选择方式后，在三维画面内按住左键拖动。滚轮缩放。');
uibutton(sceneBar,'Text','−','FontName',font,'FontColor',P.text,'BackgroundColor',P.card,...
    'Tooltip','缩小','ButtonPushedFcn',@(~,~)zoomScene(1/1.18));
uibutton(sceneBar,'Text','+','FontName',font,'FontColor',P.text,'BackgroundColor',P.card,...
    'Tooltip','放大','ButtonPushedFcn',@(~,~)zoomScene(1.18));
uibutton(sceneBar,'Text','复位','FontName',font,'FontColor',P.text,'BackgroundColor',P.card,...
    'ButtonPushedFcn',@(~,~)resetSceneCamera());

% Right: source, pairing and simulation controls.
right = section(main,'编队与仿真');
right.RowHeight = {26,48,30,24,48,30,'1x',48,30,30,1,76,197};
try, right.Scrollable='on'; catch, end
sourceRow=uigridlayout(right,[2 2]); sourceRow.Padding=[0 0 0 0];
sourceRow.RowHeight={16,30}; sourceRow.RowSpacing=2;
sourceRow.ColumnWidth={'1x',78}; sourceRow.ColumnSpacing=8; sourceRow.BackgroundColor=P.card;
fieldCaption(sourceRow,'数据源',1,1); fieldCaption(sourceRow,'UDP 端口',1,2);
sourceMode = uidropdown(sourceRow,'Items',{'演示模式 DEMO','UDP 实时接收'}, ...
    'Value','演示模式 DEMO','FontName',font,'FontSize',11,...
    'FontColor',P.text,'BackgroundColor',P.card,'ValueChangedFcn',@sourceChanged);
portField = uieditfield(sourceRow,'numeric','Value',5000,'Limits',[1024 65535], ...
    'RoundFractionalValues','on','FontName',font,'FontColor',P.text,'BackgroundColor',P.card);
sourceMode.Layout.Row=2; sourceMode.Layout.Column=1;
portField.Layout.Row=2; portField.Layout.Column=2;
actionRow = uigridlayout(right,[1 2]); actionRow.Padding=[0 0 0 0];
actionRow.ColumnWidth={'1x','1x'}; actionRow.ColumnSpacing=8; actionRow.BackgroundColor=P.card;
startBtn = uibutton(actionRow,'Text','开始','FontName',font,'FontWeight','bold', ...
    'BackgroundColor',P.accent,'FontColor',P.white,'ButtonPushedFcn',@startRun);
pauseBtn = uibutton(actionRow,'Text','暂停','FontName',font, ...
    'BackgroundColor',P.card,'FontColor',P.text,'ButtonPushedFcn',@pauseRun);
pairCaption=label(right,'虚拟跟随',12,P.text,'bold');
pairCaption.VerticalAlignment='bottom';
pairSelectors=uigridlayout(right,[2 2]); pairSelectors.RowHeight={16,30};
pairSelectors.ColumnWidth={'1x','1x'}; pairSelectors.RowSpacing=2;
pairSelectors.Padding=[0 0 0 0]; pairSelectors.ColumnSpacing=8; pairSelectors.BackgroundColor=P.card;
fieldCaption(pairSelectors,'主机（无人机）',1,1); fieldCaption(pairSelectors,'跟随（无人车）',1,2);
leaderDrop = uidropdown(pairSelectors,'Items',{'UAV_01'},'FontName',font, ...
    'FontColor',P.text,'BackgroundColor',P.card);
followerDrop = uidropdown(pairSelectors,'Items',{'UGV_01'},'FontName',font, ...
    'FontColor',P.text,'BackgroundColor',P.card,'ValueChangedFcn',@followerChanged);
leaderDrop.Layout.Row=2; leaderDrop.Layout.Column=1;
followerDrop.Layout.Row=2; followerDrop.Layout.Column=2;
pairActions=uigridlayout(right,[1 2]); pairActions.Padding=[0 0 0 0];
pairActions.ColumnWidth={'1x','1x'}; pairActions.ColumnSpacing=8; pairActions.BackgroundColor=P.card;
applyPairBtn=uibutton(pairActions,'Text','应用关系','FontName',font,...
    'FontColor',P.text,'BackgroundColor',P.card,'ButtonPushedFcn',@pairChanged);
removePairBtn=uibutton(pairActions,'Text','解除关系','FontName',font,...
    'FontColor',P.text,'BackgroundColor',P.card,'ButtonPushedFcn',@removePair);
pairTable=uitable(right,'Data',cell(0,3),'ColumnName',{'跟随','主机','状态'},...
    'ColumnWidth',{'1x','1x',70},'RowName',[],'ColumnEditable',[false false false],...
    'FontName',font,'FontSize',10,'BackgroundColor',[P.card;P.stripe]);
resetTableStyle(pairTable);
offsetGrid=uigridlayout(right,[2 3]); offsetGrid.RowHeight={16,30};
offsetGrid.ColumnWidth={'1x','1x','1x'}; offsetGrid.RowSpacing=2;
offsetGrid.ColumnSpacing=8; offsetGrid.Padding=[0 0 0 0]; offsetGrid.BackgroundColor=P.card;
fieldCaption(offsetGrid,'修正 X (m)',1,1);
fieldCaption(offsetGrid,'修正 Y (m)',1,2);
fieldCaption(offsetGrid,'修正航向 (°)',1,3);
dx = uieditfield(offsetGrid,'numeric','Value',0,'Limits',[-100 100], ...
    'FontName',font,'FontSize',11,'FontColor',P.text,'BackgroundColor',P.card,...
    'ValueChangedFcn',@offsetChanged);
dy = uieditfield(offsetGrid,'numeric','Value',0,'Limits',[-100 100], ...
    'FontName',font,'FontSize',11,'FontColor',P.text,'BackgroundColor',P.card,...
    'ValueChangedFcn',@offsetChanged);
dyaw = uieditfield(offsetGrid,'numeric','Value',0,'Limits',[-360 360], ...
    'FontName',font,'FontSize',11,'FontColor',P.text,'BackgroundColor',P.card,...
    'ValueChangedFcn',@offsetChanged);
dx.Layout.Row=2; dx.Layout.Column=1;
dy.Layout.Row=2; dy.Layout.Column=2;
dyaw.Layout.Row=2; dyaw.Layout.Column=3;
viewRow=uigridlayout(right,[1 2]); viewRow.ColumnWidth={36,'1x'};
viewRow.Padding=[0 0 0 0]; viewRow.ColumnSpacing=8; viewRow.BackgroundColor=P.card;
label(viewRow,'视角',11,P.subtext,'normal');
viewDrop = uidropdown(viewRow,'Items',{'自由三维视角','俯视 XY','侧视 XZ','跟随主机'}, ...
    'Value','自由三维视角','FontName',font,'FontColor',P.text,...
    'BackgroundColor',P.card,'ValueChangedFcn',@changeView);
pairInfo = label(right,'选择主机和车辆后点击“应用关系”；修正量只生效一次。',10,P.muted,'normal');
pairInfo.WordWrap='on';
uipanel(right,'BackgroundColor',P.border,'BorderType','none');

% ---------- Run summary ----------
statePanel=uigridlayout(right,[4 1]); statePanel.RowHeight={18,18,18,14};
statePanel.Padding=[0 2 0 0]; statePanel.RowSpacing=1; statePanel.BackgroundColor=P.card;
summaryTime = label(statePanel,'运行时间   00:00:00',11,P.text,'normal');
summaryPair = label(statePanel,'编队关联   0 组',11,P.subtext,'normal');
summaryOffset = label(statePanel,'修正量     (0.0, 0.0, 0°)',11,P.subtext,'normal');
summaryNote = label(statePanel,'演示数据 · 增量同步',10,P.muted,'normal');

% Track recorder and replay controls.
motionPanel = uigridlayout(right,[7 1]);
motionPanel.RowHeight = {18,26,26,26,26,20,29};
motionPanel.RowSpacing = 4;
motionPanel.Padding = [0 0 0 0];
motionPanel.BackgroundColor = P.card;
label(motionPanel,'轨迹录制与回放',12,P.text,'bold');
recordActions = motionButtonRow(motionPanel,3);
recordBtn = uibutton(recordActions,'Text','开始录制','FontName',font,...
    'BackgroundColor',P.accent,'FontColor',P.white,'ButtonPushedFcn',@startRecording);
stopRecordBtn = uibutton(recordActions,'Text','停止录制','FontName',font,'Enable','off',...
    'ButtonPushedFcn',@stopRecording);
saveRecordBtn = uibutton(recordActions,'Text','保存文件','FontName',font,'Enable','off',...
    'ButtonPushedFcn',@saveRecording);
fileActions = motionButtonRow(motionPanel,2);
loadRecordBtn = uibutton(fileActions,'Text','加载回放文件','FontName',font,'ButtonPushedFcn',@loadRecording);
exitReplayBtn = uibutton(fileActions,'Text','退出回放','FontName',font,'Enable','off','ButtonPushedFcn',@exitReplay);
replayDeviceDrop = uidropdown(motionPanel,'Items',{'全部设备'},'ItemsData',0,'Value',0,...
    'Enable','off','FontName',font,'ValueChangedFcn',@changeReplayDevice);
playActions = motionButtonRow(motionPanel,2);
playReplayBtn = uibutton(playActions,'Text','播放','FontName',font,'Enable','off','ButtonPushedFcn',@toggleReplay);
replaySpeed = uidropdown(playActions,'Items',{'0.5×','1×','2×','4×'},'ItemsData',[.5 1 2 4],...
    'Value',1,'Enable','off','FontName',font,'Tooltip','回放速度');
replaySlider = uislider(motionPanel,'Limits',[0 1],'Value',0,'MajorTicks',[],'MinorTicks',[],...
    'Enable','off','ValueChangedFcn',@seekReplay);
motionStatus = label(motionPanel,'就绪 · 录制当前数据源的全部设备',10,P.muted,'normal');
motionStatus.WordWrap='on';

% ---------- Runtime state ----------
devices = containers.Map('KeyType','char','ValueType','any');
offsets = containers.Map('KeyType','char','ValueType','any');
leaders = containers.Map('KeyType','char','ValueType','char');
liveLinks = containers.Map('KeyType','char','ValueType','char');
worldOrigins = containers.Map('KeyType','char','ValueType','any');
demoMotion = containers.Map('KeyType','char','ValueType','any');
initDemoPairs();
clockStart=tic; running=true; udpObj=[]; udpMessage='';
selectedID=''; rosterKeys={}; tickCount=0;
sceneTime=0;
recording=false; recordStartedAt=0; recordCount=0;
recordBuffer=zeros(0,6); recordIndex=[]; recordNodes=struct([]);
pendingTake=[]; takeUnsaved=false;
replayTake=[]; replayGraphics={}; replayPaths={};
replayPlaying=false; replayTime=0; replayLastTick=0; previousView='';
packetsWindow=0;
lastRateTime=0; shownRate=0; lastDashboardTime=0;
tm = timer('Name','AirGroundTwinV3_UI_Timer','ExecutionMode','fixedSpacing','Period',0.05,'BusyMode','drop',...
    'TimerFcn',@tick,'ErrorFcn',@timerError);
fig.WindowButtonDownFcn=@beginCameraDrag;
fig.WindowButtonUpFcn=@endCameraDrag;
fig.WindowScrollWheelFcn=@scrollScene;
try
    tick([],[]); drawnow;
    start(tm);
catch ME
    try, delete(tm); catch, end
    if isvalid(fig), delete(fig); end
    rethrow(ME);
end

% ========================== UI helpers ==============================
    function p = cardPanel(parent,bgColor)
        p = uipanel(parent,'BackgroundColor',bgColor,'BorderType','line');
        try, p.BorderColor = P.border; p.BorderWidth = 1;
        catch, try, p.HighlightColor = P.border; catch, end
        end
    end

    function setLampState(txt,stateKind)
        sourceLamp.Text = txt;
        switch stateKind
            case 'err',  sourceLamp.FontColor = P.red;
            case 'warn', sourceLamp.FontColor = P.orange;
            otherwise,   sourceLamp.FontColor = P.green;
        end
    end

    function resetTableStyle(tbl)
        % uitable has no FontColor constructor property; use the style API.
        try, removeStyle(tbl); catch, end
        try
            tbl.BackgroundColor=[P.card;P.stripe];
            addStyle(tbl,uistyle('FontColor',P.text));
        catch
            tbl.BackgroundColor=[1 1 1;0.976 0.978 0.982];
        end
    end

    function initTelemetryStyle(tbl)
        try
            addStyle(tbl,uistyle('FontColor',P.subtext),'column',1);
            addStyle(tbl,uistyle('FontColor',P.text),'column',2);
        catch
        end
    end

    function h = label(parent,txt,fs,color,weight)
        h=uilabel(parent,'Text',txt,'FontName',font,'FontSize',fs, ...
            'FontColor',color,'FontWeight',weight,'Interpreter','none');
    end

    function row = motionButtonRow(parent,count)
        row=uigridlayout(parent,[1 count]);
        row.ColumnWidth=repmat({'1x'},1,count);
        row.Padding=[0 0 0 0]; row.ColumnSpacing=6; row.BackgroundColor=P.card;
    end

    function v = stat(parent,caption,value)
        g = uigridlayout(parent,[2 1]); g.RowHeight = {14,20};
        g.Padding = [0 0 0 0]; g.RowSpacing = 2; g.BackgroundColor = P.card;
        label(g,caption,10,P.muted,'normal');
        v = label(g,value,15,P.text,'bold');
    end

    function vdivider(parent)
        uipanel(parent,'BackgroundColor',P.border,'BorderType','none');
    end

    function fieldCaption(parent,txt,r,c)
        h = label(parent,txt,10,P.muted,'normal');
        h.Layout.Row = r; h.Layout.Column = c;
    end

    function g=section(parent,titleText)
        panel=cardPanel(parent,P.card);
        g=uigridlayout(panel,[2 1]);
        g.Padding=[12 8 12 10]; g.RowSpacing=6; g.BackgroundColor=P.card;
        t=label(g,titleText,13,P.text,'bold');
        t.VerticalAlignment='top';
    end

    function floor = drawWorkspace()
        % Floor plate, 1 m grid, 2 m range ring, and metre marks.
        x0=S.x(1); x1=S.x(2); y0=S.y(1); y1=S.y(2);
        floor=patch(ax,[x0 x1 x1 x0],[y0 y0 y1 y1],[0 0 0 0],[0.990 0.991 0.994], ...
            'EdgeColor',[0.70 0.72 0.76],'LineWidth',1.0);
        minorC=[0.875 0.884 0.900]; majorC=[0.760 0.775 0.805];
        for gx=x0:x1
            c=minorC; w=0.5; if mod(gx,2)==0, c=majorC; w=0.8; end
            plot3(ax,[gx gx],[y0 y1],[0.003 0.003],'-','Color',c,'LineWidth',w);
        end
        for gy=y0:y1
            c=minorC; w=0.5; if mod(gy,2)==0, c=majorC; w=0.8; end
            plot3(ax,[x0 x1],[gy gy],[0.003 0.003],'-','Color',c,'LineWidth',w);
        end
        phi=linspace(0,2*pi,160);
        plot3(ax,2*cos(phi),2*sin(phi),0.006+0*phi,'--','Color',[0.70 0.73 0.78],'LineWidth',0.6);
        text(ax,sqrt(2)+0.12,-sqrt(2),0.04,'2 m','Color',P.muted,'FontSize',8,'FontName',font);
        for gx=ceil(x0/2)*2:2:x1
            text(ax,gx,y0-0.17,0.02,sprintf('%d',gx),'Color',P.muted,'FontSize',8, ...
                'FontName',font,'HorizontalAlignment','center');
        end
        for gy=ceil(y0/2)*2:2:y1
            text(ax,x1+0.17,gy,0.02,sprintf('%d',gy),'Color',P.muted,'FontSize',8, ...
                'FontName',font,'HorizontalAlignment','left');
        end
        text(ax,(x0+x1)/2,y0-0.48,0.02,'X (m)','Color',P.subtext,'FontSize',9, ...
            'FontName',font,'HorizontalAlignment','center');
        text(ax,x1+0.48,(y0+y1)/2,0.02,'Y (m)','Color',P.subtext,'FontSize',9, ...
            'FontName',font,'HorizontalAlignment','left');
        % Height reference at the far corner.
        plot3(ax,[x0 x0],[y1 y1],S.z,'-','Color',[0.62 0.65 0.70],'LineWidth',0.9);
        for hz=1:S.z(2)
            plot3(ax,[x0 x0+0.12],[y1 y1],[hz hz],'-','Color',[0.62 0.65 0.70],'LineWidth',0.9);
            text(ax,x0+0.20,y1,hz,sprintf('%d m',hz),'Color',P.muted,'FontSize',8,'FontName',font);
        end
        % World axes at the origin.
        L=0.9;
        plot3(ax,[0 L],[0 0],[0.009 0.009],'-','Color',[0.80 0.25 0.25],'LineWidth',1.5);
        plot3(ax,[0 0],[0 L],[0.009 0.009],'-','Color',P.green,'LineWidth',1.5);
        plot3(ax,[0 0],[0 0],[0.009 L*0.7],'-','Color',P.blue,'LineWidth',1.5);
        text(ax,L+0.1,0,0.04,'X','Color',[0.75 0.22 0.22],'FontSize',9,'FontWeight','bold','FontName',font);
        text(ax,0,L+0.1,0.04,'Y','Color',P.green,'FontSize',9,'FontWeight','bold','FontName',font);
        text(ax,0,0,L*0.7+0.1,'Z','Color',P.blue,'FontSize',9,'FontWeight','bold','FontName',font);
    end

    function applySceneLimits()
        ax.XLim=S.x; ax.YLim=S.y; ax.ZLim=S.z;
        floorPlate.FaceAlpha=1;
    end

% ========================== Runtime =================================
    function tick(~,~)
        if ~isvalid(fig), return; end
        t=toc(clockStart); tickCount=tickCount+1;
        if running
            if strcmp(currentMode,'demo')
                generateDemo(t);
            else
                receiveUDP(t);
            end
            sceneTime=t;
        end
        if replayActive
            if replayPlaying
                replayTime=min(replayTake.duration,replayTime+(t-replayLastTick)*replaySpeed.Value);
                replayLastTick=t;
                if replayTime>=replayTake.duration, setReplayPlaying(false); end
                drawReplayFrame();
            end
            drawnow limitrate;
            return;
        end
        if ~running, return; end
        updateScene(t);
        if t-lastDashboardTime>=0.20
            updateDashboard(t); lastDashboardTime=t;
        end
        if strcmp(currentMode,'demo') && strcmp(viewDrop.Value,'跟随主机') && isKey(devices,leaderDrop.Value)
            d=devices(leaderDrop.Value); camtarget(ax,d.pos);
        end
        drawnow limitrate;
    end

    function generateDemo(t)
        % Synthetic routes fit the compact floor with room for the 3 m rover offset.
        pos1=[-1.55+1.15*sin(0.68*t), 0.95+0.78*sin(0.56*t+0.45), 1.05+0.24*sin(0.9*t)];
        yaw1=atan2d(0.78*0.56*cos(0.56*t+0.45),1.15*0.68*cos(0.68*t));
        pos2=[-2.15+0.70*sin(0.57*t+1), -1.0+0.74*cos(0.61*t), 1.55+0.25*cos(0.83*t)];
        yaw2=atan2d(-0.74*0.61*sin(0.61*t),0.70*0.57*cos(0.57*t+1));
        ingest('UAV_01','uav',pos1,yaw1,t);
        ingest('UAV_02','uav',pos2,yaw2,t);
        % Independent synthetic followers; no real telemetry enters this model.
        updateVirtualCar('UGV_01','UAV_01',t);
        updateVirtualCar('UGV_02','UAV_02',t);
        packetsWindow=packetsWindow+4;
    end

    function initDemoPairs()
        leaders('UGV_01')='UAV_01'; leaders('UGV_02')='UAV_02';
        offsets('UGV_01')=[0 0 0]; offsets('UGV_02')=[0 0 0];
    end

    function updateVirtualCar(car,defaultLeader,t)
        if ~isKey(offsets,car), offsets(car)=[0 0 0]; end
        if ~isKey(leaders,car)
            % Unpaired synthetic models stay visible and hold their last pose.
            if isKey(devices,car)
                d=devices(car); ingest(car,'ugv',d.pos,d.yaw,t);
            elseif isKey(devices,defaultLeader)
                d=devices(defaultLeader); ingest(car,'ugv',[d.pos(1)+3 d.pos(2) 0],d.yaw,t);
            end
            return;
        end
        leader=leaders(car);
        if ~isKey(devices,leader), return; end
        l=devices(leader); lp=[l.pos(1:2) l.yaw];
        old=[];
        if isKey(demoMotion,car)
            old=demoMotion(car);
            if ~strcmp(old.leader,leader)
                % New synthetic leader: preserve the virtual car pose.
                old.prevLeader=lp;
            end
        end
        next=demoIncrementLocal(old,lp,offsets(car));
        next.leader=leader;
        demoMotion(car)=next;
        ingest(car,'ugv',[next.carPose(1:2) 0],next.carPose(3),t);
    end

    function receiveUDP(t)
        if isempty(udpObj), return; end
        try
            n=min(udpObj.NumDatagramsAvailable,150);
            if n==0, return; end
            datagrams=read(udpObj,n,'uint8');
            if istable(datagrams)
                for k=1:height(datagrams)
                    data=datagrams.Data(k);
                    if iscell(data), data=data{1}; end
                    parsePacket(data,t);
                end
            elseif isstruct(datagrams)
                for k=1:numel(datagrams), parsePacket(datagrams(k).Data,t); end
            else
                for k=1:numel(datagrams)
                    try, parsePacket(datagrams(k).Data,t); catch, end
                end
            end
            packetsWindow=packetsWindow+n;
        catch ME
            udpMessage=ME.message;
        end
    end

    function parsePacket(raw,t)
        try
            if iscell(raw), raw=raw{1}; end
            if isnumeric(raw), raw=native2unicode(uint8(raw(:)'),'UTF-8'); end
            z=jsondecode(char(raw));
            required={'id','type','x','y','yaw'};
            if ~all(isfield(z,required)), return; end
            id=char(string(z.id)); kind=lower(char(string(z.type)));
            if isempty(id) || ~ismember(kind,{'uav','ugv'}), return; end
            if strcmp(kind,'uav')
                if ~isfield(z,'z'), return; end
                h=double(z.z);
            else
                h=0;
            end
            p=double([z.x,z.y,h]); yawRad=double(z.yaw);
            if numel(p)~=3 || ~isscalar(yawRad) || ~all(isfinite([p,yawRad])), return; end
            % Incoming UDP yaw uses radians. Existing visual state uses degrees.
            ingest(id,kind,p,rad2deg(yawRad),t);
        catch
            % Invalid UDP packets are ignored; previously accepted states remain.
        end
    end

    function ingest(id,kind,pos,yaw,t)
        if ~isKey(devices,id)
            d=makeDevice(id,kind);
            if replayActive, setDeviceVisible(d,'off'); end
        else
            d=devices(id);
            if ~strcmp(d.kind,kind), return; end
        end
        if isempty(d.origin), d.origin=pos; end
        d.pos=pos; d.yaw=yaw; d.lastSeen=t; d.online=true;
        d.displayPos=pos;
        if strcmp(currentMode,'udp')
            % Local displacement visualization; the first sample is its own origin.
            d.displayPos=pos-d.origin;
        end
        if isempty(d.track) || norm(d.displayPos-d.track(end,:))>0.06
            d.track=[d.track;d.displayPos];
            if size(d.track,1)>350, d.track=d.track(end-349:end,:); end
        end
        devices(id)=d;
        if recording, appendRecordingSample(d,max(0,toc(clockStart)-recordStartedAt)); end
    end

    function d=makeDevice(id,kind,showRoverMarker)
        if nargin<3, showRoverMarker=strcmp(currentMode,'udp'); end
        d.id=id; d.kind=kind; d.pos=[0 0 0]; d.yaw=0;
        d.origin=[]; d.displayPos=[0 0 0];
        d.track=zeros(0,3); d.lastSeen=-Inf; d.online=false;
        d.tf=hgtransform('Parent',ax);
        if strcmp(kind,'uav')
            d.modelScale=uavModelScale;
            color=P.blue; tagInk=P.blue; tagBorder=[0.80 0.82 0.86];
            boxMesh(d.tf,[0 0 0.12],[1.15 .72 .32],[0.20 .27 .37]);
            boxMesh(d.tf,[0.35 0 0.25],[.55 .46 .18],color);
            arms=[-0.93 -0.93; -0.93 0.93; 0.93 -0.93; 0.93 0.93];
            for j=1:4
                q=arms(j,:);
                line('Parent',d.tf,'XData',[0 q(1)],'YData',[0 q(2)],'ZData',[.15 .15], ...
                    'Color',[.32 .41 .52],'LineWidth',2.0);
                boxMesh(d.tf,[q(1) q(2) .15],[.24 .24 .18],color);
                phi=linspace(0,2*pi,40);
                line('Parent',d.tf,'XData',q(1)+.43*cos(phi),'YData',q(2)+.43*sin(phi),...
                    'ZData',.28+zeros(size(phi)),'Color',color,'LineWidth',1.1);
                line('Parent',d.tf,'XData',q(1)+[-.39 .39],'YData',[q(2) q(2)],...
                    'ZData',[.28 .28],'Color',[.16 .48 .84],'LineWidth',1.2);
            end
            d.proj=plot3(ax,NaN,NaN,NaN,'--','Color',[.44 .64 .88],'LineWidth',1.1);
        else
            d.modelScale=roverModelScale;
            color=P.green; tagInk=P.green; tagBorder=[0.80 0.82 0.86];
            buildRoverMesh(d.tf);
            d.proj=gobjects(1);
        end
        d.path=plot3(ax,NaN,NaN,NaN,'-','Color',color,'LineWidth',1.6);
        d.poseMarker=gobjects(1);
        if strcmp(kind,'ugv') && showRoverMarker
            % The latest telemetry position has its own screen-sized marker.
            d.poseMarker=line('Parent',ax,'XData',NaN,'YData',NaN,'ZData',NaN,...
                'LineStyle','none','Marker','d','MarkerSize',7,...
                'MarkerFaceColor',P.green,'MarkerEdgeColor',P.white,...
                'LineWidth',1.2,'Visible','off');
        end
        d.tag=text(ax,0,0,0,'','Color',tagInk,'FontSize',9,'FontName',font, ...
            'HorizontalAlignment','center','VerticalAlignment','bottom','Interpreter','none', ...
            'BackgroundColor',[1 1 1],'EdgeColor',tagBorder,'Margin',3);
        d.target=plot3(ax,NaN,NaN,NaN,'o','Color',P.orange,'MarkerSize',5,...
            'MarkerFaceColor',P.white,'LineWidth',1.2);
        d.link=plot3(ax,NaN,NaN,NaN,'--','Color',P.orange,'LineWidth',1.0);
        d.targetTag=text(ax,0,0,0,'','Color',P.orange,'FontSize',8,...
            'FontName',font,'Interpreter','none');
    end

    function boxMesh(parent,center,sizeVec,color)
        q=sizeVec/2;
        V=[-1 -1 -1;1 -1 -1;1 1 -1;-1 1 -1; ...
           -1 -1 1;1 -1 1;1 1 1;-1 1 1].*q+center;
        F=[1 2 3 4;5 8 7 6;1 5 6 2;2 6 7 3;3 7 8 4;4 8 5 1];
        patch('Parent',parent,'Vertices',V,'Faces',F,'FaceColor',color,...
            'EdgeColor',max(0,color*.65),'LineWidth',.35,'FaceLighting','none');
    end

    function buildRoverMesh(parent)
        % Detailed static display mesh: chamfered chassis, rubber tires and sensor turret.
        charcoal=[.18 .23 .30]; bumper=[.28 .35 .43]; silver=[.76 .82 .88];
        paint=[.10 .69 .50]; glass=[.16 .32 .44]; mint=[.25 .84 .62];
        th=linspace(0,2*pi,64);
        patch('Parent',parent,'XData',1.34*cos(th),'YData',1.00*sin(th),...
            'ZData',.018+zeros(size(th)),'FaceColor',[.46 .54 .65],...
            'FaceAlpha',.22,'EdgeColor','none');

        bevelBody(parent,[0 0],.25,.51,[2.20 1.16],[2.28 1.25],.20,charcoal);
        bevelBody(parent,[0 0],.49,.79,[2.32 1.30],[2.15 1.18],.22,paint);
        bevelBody(parent,[0.02 0],.77,.91,[2.06 1.16],[1.80 1.02],.19,silver);
        boxMesh(parent,[1.20 0 .42],[.17 1.34 .21],bumper);
        boxMesh(parent,[-1.20 0 .42],[.17 1.34 .21],bumper);
        for side=[-1 1]
            boxMesh(parent,[0 side*.646 .65],[1.43 .035 .13],charcoal);
            boxMesh(parent,[0 side*.667 .67],[1.10 .020 .045],mint);
            boxMesh(parent,[1.255 side*.44 .57],[.025 .22 .10],[.70 .95 1]);
            boxMesh(parent,[-1.255 side*.44 .57],[.025 .22 .09],[.93 .24 .25]);
            for x=[-.72 .72]
                % Rubber-tire profile: shoulders, tread band, sidewall and hub.
                c=[x side*.76 .40];
                latheMesh(parent,c,'y',[-.20 -.20 -.16 -.115 .115 .16 .20 .20],...
                    [0 .28 .38 .40 .40 .38 .28 0],...
                    repmat([.075 .091 .115],7,1),32,true);
                hub=c+[0 side*.205 0];
                latheMesh(parent,hub,'y',[-.024 -.024 .024 .024],[0 .225 .225 0],...
                    repmat([.58 .66 .72],3,1),24,false);
                latheMesh(parent,hub+[0 side*.028 0],'y',[-.019 -.019 .019 .019],...
                    [0 .115 .115 0],repmat([.18 .24 .29],3,1),20,false);
                % Five metallic wheel bolts on the outboard face.
                a=(0:4)*2*pi/5;
                for j=1:5
                    b=hub+[.157*cos(a(j)) side*.031 .157*sin(a(j))];
                    latheMesh(parent,b,'y',[-.009 -.009 .009 .009],[0 .019 .019 0],...
                        repmat([.82 .87 .89],3,1),8,false);
                end
            end
        end

        bevelBody(parent,[.08 0],.88,1.12,[1.19 .87],[1.03 .75],.14,charcoal);
        boxMesh(parent,[.657 0 1.015],[.027 .61 .13],glass);
        boxMesh(parent,[.675 0 1.045],[.022 .56 .035],[.40 .70 .79]);
        bevelBody(parent,[-.08 0],1.11,1.17,[.87 .67],[.80 .62],.12,[.48 .60 .66]);
        latheMesh(parent,[-.10 0 1.17],'z',[0 0 .045 .045],...
            [0 .24 .24 0],repmat(charcoal,3,1),28,false);
        latheMesh(parent,[-.10 0 1.21],'z',[0 0 .13 .13],...
            [0 .19 .19 0],repmat([.075 .15 .20],3,1),32,false);
        latheMesh(parent,[-.10 0 1.34],'z',[0 0 .042 .042],...
            [0 .21 .21 0],repmat(silver,3,1),28,false);
        latheMesh(parent,[.31 -.22 1.17],'z',[0 0 .06 .06],...
            [0 .043 .043 0],repmat(mint,3,1),14,false);
    end

    function bevelBody(parent,xy,z0,z1,size0,size1,cut,color)
        % Octagonal chamfered prism with per-face material shading.
        a=chamferOutline(size0,cut); b=chamferOutline(size1,cut*.85);
        V=[a+xy,repmat(z0,8,1);b+xy,repmat(z1,8,1)];
        F=nan(10,8); C=zeros(10,3);
        for j=1:8
            k=mod(j,8)+1; F(j,1:4)=[j k k+8 j+8];
            C(j,:)=min(1,color*(.66+.30*(.5+.5*sin(j*pi/4))));
        end
        F(9,:)=1:8; C(9,:)=color*.54;
        F(10,:)=9:16; C(10,:)=min(1,color*1.14);
        patch('Parent',parent,'Vertices',V,'Faces',F,'FaceVertexCData',C,...
            'FaceColor','flat','FaceLighting','none','EdgeColor',color*.55,'LineWidth',.33);
    end

    function q=chamferOutline(sz,cut)
        a=sz(1)/2; b=sz(2)/2; c=min([cut a*.7 b*.7]);
        q=[-a+c -b; a-c -b; a -b+c; a b-c; a-c b; -a+c b; -a b-c; -a -b+c];
    end

    function latheMesh(parent,center,axisName,h,r,colors,n,tread)
        % A single mesh for each rotational part; the display wheel axis is lateral.
        phi=(0:n-1)'*2*pi/n; nr=numel(r);
        V=zeros(n*nr,3); F=zeros(n*(nr-1),4); C=zeros(n*(nr-1),3);
        for k=1:nr
            ix=(k-1)*n+(1:n);
            if strcmp(axisName,'y')
                V(ix,:)=[r(k)*cos(phi),repmat(h(k),n,1),r(k)*sin(phi)]+center;
            else
                V(ix,:)=[r(k)*cos(phi),r(k)*sin(phi),repmat(h(k),n,1)]+center;
            end
        end
        for k=1:nr-1
            for j=1:n
                j2=mod(j,n)+1; ix=(k-1)*n+j;
                F(ix,:)=[(k-1)*n+j (k-1)*n+j2 k*n+j2 k*n+j];
                shade=.70+.27*(.5+.5*sin(phi(j)+.45));
                if tread && k==4, shade=shade*(.80+.20*mod(j,2)); end
                C(ix,:)=min(1,colors(k,:)*shade);
            end
        end
        patch('Parent',parent,'Vertices',V,'Faces',F,'FaceVertexCData',C,...
            'FaceColor','flat','FaceLighting','none','EdgeColor','none');
    end

    function updateScene(t)
        ids=sort(keys(devices)); uavs={}; cars={};
        isLive=strcmp(currentMode,'udp');
        showWorld=isLive && strcmp(liveCoordView.Value,'world');
        sceneMin=[Inf Inf Inf]; sceneMax=[-Inf -Inf -Inf];
        for k=1:numel(ids)
            d=devices(ids{k}); d.online=t-d.lastSeen<=2;
            if d.online && strcmp(d.kind,'uav'), uavs{end+1}=d.id; end %#ok<AGROW>
            if d.online && strcmp(d.kind,'ugv'), cars{end+1}=d.id; end %#ok<AGROW>
            devices(ids{k})=d;
        end
        refreshRoster(ids,uavs,cars);
        for k=1:numel(ids)
            id=ids{k}; d=devices(id);
            shift=[0 0 0];
            inView=~isLive || strcmp(id,selectedID);
            if showWorld
                shift=worldDisplayShift(d);
                inView=~isempty(shift);
            end
            visible='off';
            if d.online && inView, visible='on'; end
            setDeviceVisible(d,visible);
            if strcmp(visible,'off'), continue; end
            p=d.displayPos+shift;
            track=d.track+shift;
            sceneMin=min(sceneMin,min([p;track],[],1));
            sceneMax=max(sceneMax,max([p;track],[],1));
            suffix='';
            if showWorld
                suffix='  统一';
            elseif isLive
                suffix='  局部';
            elseif strcmp(d.kind,'ugv')
                suffix='  仿真';
            end
            drawDevicePose(d,p,deg2rad(d.yaw),track,suffix);
            if strcmp(currentMode,'demo') && strcmp(d.kind,'ugv') && isKey(leaders,id) && isKey(devices,leaders(id))
                l=devices(leaders(id));
                if l.online
                    r=p+[0 0 1.38*d.modelScale];
                    set(d.target,'XData',r(1),'YData',r(2),'ZData',r(3),'Visible','on');
                    set(d.link,'XData',[l.pos(1) r(1)],'YData',[l.pos(2) r(2)],...
                        'ZData',[l.pos(3) r(3)],'Visible','on');
                    d.targetTag.Position=0.5*l.pos+0.5*r+[0.12 0 0];
                    d.targetTag.String=['→ ' id]; d.targetTag.Visible='on';
                end
            end
        end
        fitSceneBounds(sceneMin,sceneMax);
    end

    function setDeviceVisible(d,visible)
        d.path.Visible=visible; d.tag.Visible=visible; d.tf.Visible=visible;
        if isgraphics(d.proj), d.proj.Visible=visible; end
        if isgraphics(d.poseMarker), d.poseMarker.Visible=visible; end
        d.target.Visible='off'; d.link.Visible='off'; d.targetTag.Visible='off';
    end

    function drawDevicePose(d,p,yawRad,track,suffix)
        d.tf.Matrix=makehgtform('translate',p,'zrotate',yawRad,'scale',d.modelScale);
        if ~isempty(track)
            set(d.path,'XData',track(:,1),'YData',track(:,2),'ZData',track(:,3)+0.012);
        end
        if isgraphics(d.poseMarker)
            % Lift the marker clear of the roof while retaining the true X/Y.
            set(d.poseMarker,'XData',p(1),'YData',p(2),'ZData',p(3)+1.48*d.modelScale);
            tagHeight=2.0;
        elseif strcmp(d.kind,'ugv')
            tagHeight=1.55;
        else
            tagHeight=0.7;
        end
        d.tag.Position=p+[0 0 tagHeight*d.modelScale+0.06];
        d.tag.String=[sprintf('%s   %.1f, %.1f, %.1f m',d.id,p) suffix];
        if isgraphics(d.proj)
            set(d.proj,'XData',[p(1) p(1)],'YData',[p(2) p(2)],'ZData',[0 p(3)]);
        end
    end

    function fitSceneBounds(sceneMin,sceneMax)
        % Keep the 8 m field in view. Expand the view only for outlying data.
        lower=[S.x(1) S.y(1) S.z(1)];
        upper=[S.x(2) S.y(2) S.z(2)];
        below=sceneMin<lower;
        above=sceneMax>upper-[0 0 0.35];
        lower(below)=floor(sceneMin(below)-0.35);
        upper(above)=ceil(sceneMax(above)+0.35);
        if sceneMin(3)<0, floorAlpha=0.25; else, floorAlpha=1; end
        if floorPlate.FaceAlpha~=floorAlpha, floorPlate.FaceAlpha=floorAlpha; end
        limits=[lower;upper];
        if ~isequal(limits,[ax.XLim(:),ax.YLim(:),ax.ZLim(:)])
            ax.XLim=limits(:,1)'; ax.YLim=limits(:,2)'; ax.ZLim=limits(:,3)';
            if ~cameraManual, changeView([],[]); end
        end
    end

    function refreshRoster(ids,uavs,cars)
        rosterKeys=ids;
        if ~isempty(ids) && ~ismember(selectedID,ids)
            selectedID=ids{1};
            loadOriginEditor();
        end
        isLive=strcmp(currentMode,'udp');
        rows=cell(numel(ids),3+isLive);
        for i=1:numel(ids)
            d=devices(ids{i});
            kind='小车'; if strcmp(d.kind,'uav'), kind='无人机'; end
            status='离线'; if d.online, status='在线'; end
            rows(i,1:3)={d.id,kind,status};
            if isLive
                if isempty(worldOriginFor(d)), rows{i,4}='待设'; else, rows{i,4}='已设'; end
            end
        end
        if ~isequal(deviceList.Data,rows)
            deviceList.Data=rows;
            try
                resetTableStyle(deviceList);
                for i=1:size(rows,1)
                    c=P.green; if strcmp(rows{i,2},'无人机'), c=P.blue; end
                    addStyle(deviceList,uistyle('FontColor',c),'cell',[i 2]);
                    c=P.subtext; if strcmp(rows{i,3},'离线'), c=P.red; end
                    addStyle(deviceList,uistyle('FontColor',c),'cell',[i 3]);
                    if isLive && strcmp(rows{i,4},'已设')
                        addStyle(deviceList,uistyle('FontColor',P.green),'cell',[i 4]);
                    end
                end
            catch
            end
        end
        changedL=syncDropdown(leaderDrop,uavs,'无在线无人机');
        changedF=syncDropdown(followerDrop,cars,'无在线小车');
        if changedL || changedF, followerChanged([],[]); end
        hasPairChoice=~isempty(uavs) && ~isempty(cars);
        if hasPairChoice
            applyPairBtn.Enable='on'; removePairBtn.Enable='on';
        else
            applyPairBtn.Enable='off'; removePairBtn.Enable='off';
        end
        refreshPairTable();
        onlineText.Text=sprintf('%02d',numel(uavs)+numel(cars));
        uavText.Text=sprintf('%02d',numel(uavs));
        ugvText.Text=sprintf('%02d',numel(cars));
        if strcmp(currentMode,'demo')
            summaryPair.Text=sprintf('虚拟关系   %d 组',leaders.Count);
        else
            summaryPair.Text=sprintf('关系备注   %d 组',liveLinks.Count);
        end
    end

    function changed=syncDropdown(h,items,placeholder)
        if isempty(items), items={placeholder}; end
        changed=~isequal(h.Items,items);
        if changed
            old=h.Value; h.Items=items;
            if ismember(old,items), h.Value=old; else, h.Value=items{1}; end
        end
    end

    function refreshPairTable()
        rel=leaders; if strcmp(currentMode,'udp'), rel=liveLinks; end
        ids=sort(keys(devices)); rows=cell(0,3);
        for i=1:numel(ids)
            id=ids{i}; d=devices(id);
            if ~strcmp(d.kind,'ugv'), continue; end
            l='—'; status='未关联';
            if isKey(rel,id)
                l=rel(id); status='离线';
                if d.online && isKey(devices,l)
                    ld=devices(l);
                    if ld.online
                        if strcmp(currentMode,'demo'), status='仿真同步'; else, status='已备注'; end
                    end
                end
            end
            rows(end+1,:)={id,l,status}; %#ok<AGROW>
        end
        if ~isequal(pairTable.Data,rows)
            pairTable.Data=rows;
            try
                resetTableStyle(pairTable);
                for i=1:size(rows,1)
                    c=P.muted;
                    if strcmp(rows{i,3},'仿真同步') || strcmp(rows{i,3},'已备注'), c=P.green; end
                    if strcmp(rows{i,3},'离线'), c=P.red; end
                    addStyle(pairTable,uistyle('FontColor',c),'cell',[i 3]);
                end
            catch
            end
        end
    end

    function updateDashboard(t)
        if t-lastRateTime>=0.8
            shownRate=packetsWindow/max(.01,t-lastRateTime);
            packetsWindow=0; lastRateTime=t;
        end
        rateText.Text=sprintf('%.1f Hz',shownRate);
        summaryTime.Text=sprintf('运行时间   %02d:%02d:%02d',floor(t/3600),mod(floor(t/60),60),mod(floor(t),60));
        showSelected([],[]);
        car=followerDrop.Value;
        if strcmp(currentMode,'demo') && isKey(demoMotion,car)
            off=offsets(car);
            summaryOffset.Text=sprintf('修正量 (%+.1f,%+.1f,%+.0f°)',off(1),off(2),off(3));
        end
        if strcmp(currentMode,'udp') && ~isempty(udpMessage)
            setLampState('●  UDP 接收异常','err');
        end
        if recording
            motionStatus.Text=sprintf('●  录制中  %.1f s  ·  %d 台 / %d 帧',...
                t-recordStartedAt,numel(recordNodes),recordCount);
        end
    end

% ========================== Track recording =============================
    function startRecording(~,~)
        if replayActive || recording || ~running, return; end
        if takeUnsaved
            choice=uiconfirm(fig,'上一段录制尚未保存。是否舍弃它并开始新录制？','开始录制',...
                'Options',{'舍弃并开始','取消'},'DefaultOption',2,'CancelOption',2);
            if ~strcmp(choice,'舍弃并开始'), return; end
        end
        recordStartedAt=toc(clockStart);
        recordCount=0;
        recordBuffer=zeros(4096,6);
        recordIndex=containers.Map('KeyType','char','ValueType','double');
        recordNodes=struct('id',{},'kind',{},'originRaw',{},'worldShift',{},'time',{},'xyzLocal',{},'yawRad',{});
        pendingTake=[];
        takeUnsaved=false;
        recording=true;
        ids=keys(devices);
        for j=1:numel(ids)
            d=devices(ids{j});
            if recordStartedAt-d.lastSeen<=2, appendRecordingSample(d,0); end
        end
        motionStatus.Text='●  录制中 · 包含新上线设备';
        motionStatus.FontColor=P.red;
        updateMotionButtons();
    end

    function appendRecordingSample(d,elapsed)
        if ~isKey(recordIndex,d.id)
            rawOrigin=d.origin;
            if strcmp(currentMode,'demo'), rawOrigin=[0 0 0]; end
            recordNodes(end+1)=struct('id',d.id,'kind',d.kind,'originRaw',rawOrigin,...
                'worldShift',[],'time',[],'xyzLocal',[],'yawRad',[]);
            recordIndex(d.id)=numel(recordNodes);
        end
        recordCount=recordCount+1;
        if recordCount>size(recordBuffer,1), recordBuffer(2*size(recordBuffer,1),6)=0; end
        recordBuffer(recordCount,:)=[elapsed,recordIndex(d.id),d.displayPos,deg2rad(d.yaw)];
    end

    function stopRecording(~,~)
        if ~recording, return; end
        recording=false;
        elapsed=max(0,toc(clockStart)-recordStartedAt);
        if recordCount==0
            motionStatus.Text='本段录制没有收到位姿';
        else
            samples=recordBuffer(1:recordCount,:);
            for j=1:numel(recordNodes)
                rows=samples(samples(:,2)==j,:);
                recordNodes(j).time=rows(:,1);
                recordNodes(j).xyzLocal=rows(:,3:5);
                recordNodes(j).yawRad=rows(:,6);
                if strcmp(currentMode,'demo')
                    recordNodes(j).worldShift=[0 0 0];
                elseif isKey(devices,recordNodes(j).id)
                    recordNodes(j).worldShift=worldDisplayShift(devices(recordNodes(j).id));
                end
            end
            pendingTake=struct('format','AirGroundTwin.MotionTracks','version',1,...
                'source',currentMode,'duration',max(elapsed,samples(end,1)),'tracks',recordNodes);
            takeUnsaved=true;
            motionStatus.Text=sprintf('录制完成 · %d 台 / %d 帧，待保存',numel(recordNodes),recordCount);
        end
        recordBuffer=zeros(0,6); recordNodes=struct([]); recordIndex=[];
        motionStatus.FontColor=P.subtext;
        updateMotionButtons();
    end

    function saveRecording(~,~)
        if isempty(pendingTake) || recording, return; end
        defaultName=['AirGroundTracks_' char(datetime('now','Format','yyyyMMdd_HHmmss')) '.mat'];
        [name,folder]=uiputfile('*.mat','保存录制文件',defaultName);
        if isequal(name,0), return; end
        [~,~,ext]=fileparts(name);
        if ~strcmpi(ext,'.mat')
            uialert(fig,'请使用 .mat 文件扩展名。','保存录制');
            return;
        end
        motionRecording=pendingTake; %#ok<NASGU>
        stagingPath=[tempname(folder) '.mat'];
        cleanup=onCleanup(@()deleteStagedRecording(stagingPath)); %#ok<NASGU>
        try
            save(stagingPath,'motionRecording','-v7');
            [ok,message]=movefile(stagingPath,fullfile(folder,name),'f');
            if ~ok, error('AirGroundTwin:SaveRecording', '%s',message); end
        catch ME
            uialert(fig,ME.message,'保存录制失败');
            return;
        end
        takeUnsaved=false;
        motionStatus.Text=['已保存 · ' name];
    end

    function deleteStagedRecording(path)
        if isfile(path)
            try, delete(path); catch, end
        end
    end

% ========================== Replay =============================
    function loadRecording(~,~)
        if recording || replayActive, return; end
        [name,folder]=uigetfile('*.mat','打开轨迹录制文件');
        if isequal(name,0), return; end
        try
            path=fullfile(folder,name);
            info=whos('-file',path,'motionRecording');
            if numel(info)~=1 || ~strcmp(info.class,'struct')
                error('AirGroundTwin:RecordingFormat','请选择本程序保存的轨迹文件。');
            end
            loaded=load(path,'motionRecording');
            take=loaded.motionRecording;
            validateMotionRecording(take);
        catch ME
            uialert(fig,ME.message,'加载录制失败');
            return;
        end
        enterReplay(take);
    end

    function enterReplay(take)
        replayTake=take;
        replayGraphics=cell(1,numel(take.tracks));
        replayPaths=cell(1,numel(take.tracks));
        try
            for j=1:numel(take.tracks)
                tr=take.tracks(j);
                replayGraphics{j}=makeDevice(tr.id,tr.kind,true);
                setDeviceVisible(replayGraphics{j},'off');
                replayPaths{j}=tr.xyzLocal;
                if ~isempty(tr.worldShift), replayPaths{j}=tr.xyzLocal+tr.worldShift; end
            end
        catch ME
            removeReplayGraphics();
            replayTake=[];
            uialert(fig,ME.message,'创建回放模型失败');
            return;
        end

        replayActive=true;
        replayTime=0;
        setReplayPlaying(false);
        previousView=viewDrop.Value;
        viewDrop.Value='自由三维视角';
        viewDrop.Items={'自由三维视角','俯视 XY','侧视 XZ'};
        ids=keys(devices);
        for j=1:numel(ids), setDeviceVisible(devices(ids{j}),'off'); end
        originPanel.Visible='off'; left.RowHeight=localRows;
        setDeviceColumns(false);
        rows=cell(numel(take.tracks),3);
        choices={'全部设备'};
        for j=1:numel(take.tracks)
            tr=take.tracks(j);
            kind='小车'; if strcmp(tr.kind,'uav'), kind='无人机'; end
            frame='局部'; if ~isempty(tr.worldShift), frame='统一'; end
            rows(j,:)={tr.id,kind,frame};
            choices{j+1}=['单看 · ' tr.id]; %#ok<AGROW>
        end
        deviceList.ColumnName={'设备','类型','坐标'};
        deviceList.Data=rows;
        resetTableStyle(deviceList);
        replayDeviceDrop.Value=0;
        replayDeviceDrop.Items=choices;
        replayDeviceDrop.ItemsData=0:numel(take.tracks);
        replaySlider.Value=0;
        replaySlider.Limits=[0 max(take.duration,1e-6)];
        telemetry.Data=cell(6,2);
        deviceHint.Text='点击设备可单独回放。局部轨迹按各设备原点绘制。';
        setLampState('●  文件回放','ok');
        runText.Text='回放'; runText.FontColor=P.accent;
        rateText.Text='—';
        onlineText.Text='—';
        uavText.Text=sprintf('%02d',sum(strcmp({take.tracks.kind},'uav')));
        ugvText.Text=sprintf('%02d',sum(strcmp({take.tracks.kind},'ugv')));
        summaryNote.Text='历史位姿 · 文件回放';
        motionStatus.FontColor=P.subtext;
        updateMotionButtons();
        changeReplayDevice([],[]);
        fitDefaultCamera();
    end

    function exitReplay(~,~)
        if ~replayActive, return; end
        setReplayPlaying(false);
        removeReplayGraphics();
        replayTake=[];
        replayActive=false;
        isLive=strcmp(currentMode,'udp');
        setDeviceColumns(isLive);
        telemetry.Data=cell(6,2);
        if isLive
            left.RowHeight(7)={164}; originPanel.Visible='on';
            loadOriginEditor();
            if strcmp(liveCoordView.Value,'world')
                summaryNote.Text='实时遥测 · 统一坐标';
            else
                summaryNote.Text='实时遥测 · 单设备局部';
            end
            setLampState('●  UDP 只读遥测','ok');
            runText.Text='实时'; runText.FontColor=P.green;
        else
            viewDrop.Items={'自由三维视角','俯视 XY','侧视 XZ','跟随主机'};
            summaryNote.Text='演示数据 · 增量同步';
            setLampState('●  演示数据源 · 正常','ok');
            runText.Text='演示'; runText.FontColor=P.orange;
            applySceneLimits();
        end
        if ~running, pauseRun([],[]); end
        if ismember(previousView,viewDrop.Items), viewDrop.Value=previousView; end
        motionStatus.Text='就绪 · 可录制或加载文件';
        updateMotionButtons();
        updateScene(sceneTime);
        updateDashboard(toc(clockStart));
        changeView([],[]);
    end

    function removeReplayGraphics()
        for j=1:numel(replayGraphics)
            if ~isempty(replayGraphics{j}), deleteDeviceGraphics(replayGraphics{j}); end
        end
        replayGraphics={}; replayPaths={};
    end

    function toggleReplay(~,~)
        if ~replayActive || replayTake.duration<=0, return; end
        if replayPlaying
            setReplayPlaying(false);
        else
            if replayTime>=replayTake.duration, replayTime=0; end
            replayLastTick=toc(clockStart);
            setReplayPlaying(true);
        end
        drawReplayFrame();
    end

    function setReplayPlaying(playing)
        replayPlaying=playing;
        if playing, playReplayBtn.Text='暂停回放'; else, playReplayBtn.Text='播放'; end
    end

    function seekReplay(~,event)
        if ~replayActive, return; end
        setReplayPlaying(false);
        replayTime=min(replayTake.duration,event.Value);
        drawReplayFrame();
    end

    function changeReplayDevice(~,~)
        if ~replayActive, return; end
        wanted=replayDeviceDrop.Value;
        lo=[Inf Inf Inf]; hi=[-Inf -Inf -Inf];
        for j=1:numel(replayPaths)
            if wanted==0 || wanted==j
                lo=min(lo,min(replayPaths{j},[],1)); hi=max(hi,max(replayPaths{j},[],1));
            end
        end
        fitSceneBounds(lo,hi);
        drawReplayFrame();
    end

    function drawReplayFrame()
        wanted=replayDeviceDrop.Value;
        for j=1:numel(replayTake.tracks)
            d=replayGraphics{j}; tr=replayTake.tracks(j);
            show=wanted==0 || wanted==j;
            index=sampleIndexAtTime(tr.time,replayTime);
            if ~show || index==0
                setDeviceVisible(d,'off');
                continue;
            end
            path=replayPaths{j};
            % Keep every recorded frame in the file. Bound plotted vertices only.
            drawIndices=round(linspace(1,index,min(index,2000)));
            suffix='  回放 · 统一';
            if isempty(tr.worldShift), suffix='  回放 · 局部'; end
            setDeviceVisible(d,'on');
            drawDevicePose(d,path(index,:),tr.yawRad(index),path(drawIndices,:),suffix);
        end
        if wanted>0
            tr=replayTake.tracks(wanted);
            index=sampleIndexAtTime(tr.time,replayTime);
            xyz='—'; yaw='—';
            if index>0
                xyz=sprintf('%.2f / %.2f / %.2f m',replayPaths{wanted}(index,:));
                yaw=sprintf('%.4f rad',tr.yawRad(index));
            end
            frame='局部'; if ~isempty(tr.worldShift), frame='统一'; end
            telemetry.Data={'设备',tr.id;'坐标系',frame;'X/Y/Z',xyz;'Yaw',yaw};
        else
            telemetry.Data=cell(0,2);
        end
        replaySlider.Value=replayTime;
        state='已暂停';
        if replayPlaying
            state='播放中';
        elseif replayTime>=replayTake.duration
            state='已到结尾';
        elseif replayTime==0
            state='待播放';
        end
        motionStatus.Text=sprintf('%s · %.2f / %.2f s',state,replayTime,replayTake.duration);
    end

    function updateMotionButtons()
        set(recordBtn,'Enable',onOff(~recording && ~replayActive && running));
        set(stopRecordBtn,'Enable',onOff(recording));
        set(saveRecordBtn,'Enable',onOff(~isempty(pendingTake) && ~recording && ~replayActive));
        set(loadRecordBtn,'Enable',onOff(~recording && ~replayActive));
        set(exitReplayBtn,'Enable',onOff(replayActive));
        set(replayDeviceDrop,'Enable',onOff(replayActive));
        canPlay=replayActive && replayTake.duration>0;
        set(playReplayBtn,'Enable',onOff(canPlay));
        set(replaySpeed,'Enable',onOff(canPlay));
        set(replaySlider,'Enable',onOff(canPlay));
        sourceControls={sourceMode,portField,startBtn,pauseBtn};
        for j=1:numel(sourceControls)
            sourceControls{j}.Enable=onOff(~replayActive && ~recording);
        end
        set([leaderDrop,followerDrop],'Enable',onOff(~replayActive));
        set([dx,dy,dyaw],'Enable',onOff(~replayActive && strcmp(currentMode,'demo')));
        if replayActive, set([applyPairBtn,removePairBtn],'Enable','off'); end
    end

% ========================== Interaction =============================
    function origin = worldOriginFor(d)
        origin=[];
        if isKey(worldOrigins,d.id)
            saved=worldOrigins(d.id);
            if strcmp(saved.kind,d.kind), origin=saved; end
        end
    end

    function shift = worldDisplayShift(d)
        origin=worldOriginFor(d);
        if isempty(origin)
            shift=[];
            return;
        end
        shift=origin.xyz;
        if strcmp(origin.basis,'device')
            % The stored path is relative to frame one. Restore its raw origin.
            shift=shift+d.origin;
        end
    end

    function loadOriginEditor()
        if ~strcmp(currentMode,'udp'), return; end
        xyz=[0 0 0]; basis='device'; canEdit='off'; canClear='off';
        titleText='设备原点 · 请选择设备';
        if ~isempty(selectedID) && isKey(devices,selectedID)
            d=devices(selectedID);
            canEdit='on';
            titleText=['设备原点 · ' d.id];
            origin=worldOriginFor(d);
            if ~isempty(origin)
                xyz=origin.xyz;
                basis=origin.basis;
                canClear='on';
            end
        end
        originTitle.Text=titleText;
        originTitle.Tooltip=selectedID;
        for j=1:3
            originFields(j).Value=xyz(j);
            originFields(j).Enable=canEdit;
        end
        originBasis.Value=basis;
        originBasis.Enable=canEdit;
        applyOriginBtn.Enable=canEdit;
        clearOriginBtn.Enable=canClear;
    end

    function applyWorldOrigin(~,~)
        if ~strcmp(currentMode,'udp') || isempty(selectedID) || ~isKey(devices,selectedID), return; end
        xyz=[originFields(1).Value originFields(2).Value originFields(3).Value];
        if ~all(isfinite(xyz))
            uialert(fig,'请为 X、Y、Z 填写有限的数值。','坐标输入');
            return;
        end
        d=devices(selectedID);
        worldOrigins(selectedID)=struct('xyz',xyz,'basis',originBasis.Value,'kind',d.kind);
        liveCoordView.Value='world';
        loadOriginEditor();
        changeLiveCoordView([],[]);
    end

    function clearWorldOrigin(~,~)
        if ~strcmp(currentMode,'udp') || isempty(selectedID) || ~isKey(worldOrigins,selectedID), return; end
        remove(worldOrigins,selectedID);
        if worldOrigins.Count==0, liveCoordView.Value='local'; end
        loadOriginEditor();
        changeLiveCoordView([],[]);
    end

    function changeLiveCoordView(~,~)
        if ~strcmp(currentMode,'udp'), return; end
        if strcmp(liveCoordView.Value,'world')
            summaryNote.Text='实时遥测 · 统一坐标';
        else
            summaryNote.Text='实时遥测 · 单设备局部';
        end
        updateScene(sceneTime);
        showSelected([],[]);
    end

    function showSelected(~,event)
        if replayActive
            if ~isempty(event) && ~isempty(event.Indices)
                row=event.Indices(1,1);
                if row>=1 && row<=numel(replayTake.tracks)
                    replayDeviceDrop.Value=row;
                    changeReplayDevice([],[]);
                end
            end
            return;
        end
        if ~isempty(event) && ~isempty(event.Indices)
            i=event.Indices(1,1);
            if i>=1 && i<=numel(rosterKeys) && ~strcmp(selectedID,rosterKeys{i})
                selectedID=rosterKeys{i};
                loadOriginEditor();
                if strcmp(currentMode,'udp') && ~running, updateScene(sceneTime); end
            end
        end
        if ~isempty(selectedID) && isKey(devices,selectedID)
            d=devices(selectedID);
            state='离线'; if d.online, state='在线'; end
            kind='小车 UGV'; if strcmp(d.kind,'uav'), kind='无人机 UAV'; end
            yawText=sprintf('%.1f°',d.yaw);
            if strcmp(currentMode,'udp'), yawText=sprintf('%.4f rad',deg2rad(d.yaw)); end
            telemetry.Data={'设备',d.id;'类型',kind;'状态',state;'上报 X/Y',sprintf('%.2f / %.2f m',d.pos(1:2)); ...
                '上报 Z',sprintf('%.2f m',d.pos(3));'Yaw',yawText};
            if strcmp(currentMode,'udp')
                shift=worldDisplayShift(d);
                age=max(0,toc(clockStart)-d.lastSeen);
                if isempty(shift)
                    deviceHint.Text=sprintf('局部位移：%.2f / %.2f m\n原点待设置 · %.2f s 前',d.displayPos(1:2),age);
                else
                    deviceHint.Text=sprintf('统一坐标：%.2f / %.2f / %.2f m\n原点已设置 · %.2f s 前',d.displayPos+shift,age);
                end
            else
                deviceHint.Text=sprintf('合成数据 / %s · %.2f s 前',upper(d.kind),max(0,toc(clockStart)-d.lastSeen));
            end
        end
    end

    function followerChanged(~,~)
        car=followerDrop.Value;
        rel=leaders; if strcmp(currentMode,'udp'), rel=liveLinks; end
        if strcmp(currentMode,'demo')
            if isKey(offsets,car)
                o=offsets(car); dx.Value=o(1); dy.Value=o(2); dyaw.Value=o(3);
            else
                dx.Value=0; dy.Value=0; dyaw.Value=0;
            end
        end
        if isKey(rel,car) && ismember(rel(car),leaderDrop.Items)
            leaderDrop.Value=rel(car);
        end
    end

    function pairChanged(~,~)
        car=followerDrop.Value; lead=leaderDrop.Value;
        if ~isKey(devices,car) || ~isKey(devices,lead), return; end
        cd=devices(car); ld=devices(lead);
        if ~cd.online || ~ld.online || ~strcmp(cd.kind,'ugv') || ~strcmp(ld.kind,'uav'), return; end
        if strcmp(currentMode,'demo')
            leaders(car)=lead;
            pairInfo.Text=sprintf('已应用仿真关系：%s 跟随 %s',car,lead);
        else
            % Real-node relations are display metadata only.
            liveLinks(car)=lead;
            pairInfo.Text=sprintf('已记录关系备注：%s → %s',car,lead);
        end
        refreshPairTable();
    end

    function removePair(~,~)
        car=followerDrop.Value;
        if strcmp(currentMode,'demo')
            if isKey(leaders,car), remove(leaders,car); end
            if isKey(demoMotion,car)
                m=demoMotion(car); m.leader=''; demoMotion(car)=m;
            end
            pairInfo.Text=sprintf('已解除 %s 的仿真关系',car);
        else
            if isKey(liveLinks,car), remove(liveLinks,car); end
            pairInfo.Text=sprintf('已删除 %s 的关系备注',car);
        end
        refreshPairTable();
    end

    function offsetChanged(~,~)
        if ~strcmp(currentMode,'demo'), return; end
        if isKey(devices,followerDrop.Value)
            offsets(followerDrop.Value)=[dx.Value dy.Value dyaw.Value];
            summaryOffset.Text=sprintf('修正量 (%+.1f,%+.1f,%+.0f°)',dx.Value,dy.Value,dyaw.Value);
        end
    end

    function fitDefaultCamera()
        useAutomaticCamera();
        view(ax,[-35 38]);
    end

    function changeView(~,~)
        if strcmp(viewDrop.Value,'自由三维视角')
            fitDefaultCamera();
            return;
        end
        useAutomaticCamera();
        switch viewDrop.Value
            case '俯视 XY'
                view(ax,0,90);
            case '侧视 XZ'
                view(ax,0,0);
            case '跟随主机'
                view(ax,[-35 33]);
                try, camzoom(ax,1.22); catch, end
        end
    end

    function useAutomaticCamera()
        endCameraDrag([],[]);
        cameraManual=false;
        ax.CameraTargetMode='auto';
        ax.CameraPositionMode='auto';
        ax.CameraUpVectorMode='auto';
        ax.CameraViewAngleMode='auto';
    end

    function lockSceneCamera()
        if cameraManual, return; end
        % Freeze camera properties so changing world bounds cannot reset the view.
        ax.CameraTargetMode='manual';
        ax.CameraPositionMode='manual';
        ax.CameraUpVectorMode='manual';
        ax.CameraViewAngleMode='manual';
        cameraManual=true;
    end

    function beginCameraDrag(~,~)
        cursor=fig.CurrentPoint;
        if ~strcmp(fig.SelectionType,'normal') || ~pointerInScene(cursor), return; end
        sceneDrag=struct('lastPoint',cursor,'mode',cameraDragMode.Value);
        fig.Pointer='fleur';
        fig.WindowButtonMotionFcn=@moveSceneCamera;
    end

    function moveSceneCamera(~,~)
        if isempty(sceneDrag), return; end
        cursor=fig.CurrentPoint;
        delta=cursor-sceneDrag.lastPoint;
        sceneDrag.lastPoint=cursor;
        if ~any(delta), return; end
        lockSceneCamera();
        if ~strcmp(viewDrop.Value,'自由三维视角') && ...
                (strcmp(viewDrop.Value,'跟随主机') || strcmp(sceneDrag.mode,'orbit'))
            viewDrop.Value='自由三维视角';
        end
        viewport=ax.InnerPosition;
        position=ax.CameraPosition;
        target=ax.CameraTarget;
        if strcmp(sceneDrag.mode,'pan')
            shift=cameraPanOffset(position,target,ax.CameraUpVector,...
                ax.CameraViewAngle,viewport(4),delta);
            ax.CameraPosition=position+shift;
            ax.CameraTarget=target+shift;
        else
            [azimuth,elevation,radius]=cart2sph(position(1)-target(1),...
                position(2)-target(2),position(3)-target(3));
            azimuth=azimuth-2*pi*delta(1)/max(1,viewport(3));
            elevation=max(-pi*.495,min(pi*.495,elevation-pi*delta(2)/max(1,viewport(4))));
            [x,y,z]=sph2cart(azimuth,elevation,radius);
            ax.CameraPosition=target+[x y z];
            ax.CameraUpVector=[0 0 1];
        end
    end

    function endCameraDrag(~,~)
        if isempty(sceneDrag), return; end
        sceneDrag=[];
        fig.WindowButtonMotionFcn='';
        fig.Pointer='arrow';
    end

    function inside=pointerInScene(cursor)
        bounds=getpixelposition(ax,true);
        inside=all(cursor>=bounds(1:2)) && all(cursor<=bounds(1:2)+bounds(3:4));
    end

    function scrollScene(~,event)
        if pointerInScene(fig.CurrentPoint) && event.VerticalScrollCount~=0
            zoomScene(1.18^(-event.VerticalScrollCount));
        end
    end

    function zoomScene(factor)
        lockSceneCamera();
        ax.CameraViewAngle=max(1,min(100,ax.CameraViewAngle/factor));
    end

    function resetSceneCamera()
        viewDrop.Value='自由三维视角';
        if strcmp(currentMode,'demo') && ~replayActive, applySceneLimits(); end
        fitDefaultCamera();
    end

    function sourceChanged(~,~)
        if replayActive || recording, return; end
        pauseRun([],[]); startRun([],[]);
    end

    function startRun(~,~)
        if replayActive || recording, return; end
        desired='demo'; if strcmp(sourceMode.Value,'UDP 实时接收'), desired='udp'; end
        changed=~strcmp(desired,currentMode);
        if changed
            clearDevices();
            if strcmp(desired,'demo'), initDemoPairs(); end
        end
        if strcmp(desired,'udp')
            try
                udpObj=[];
                udpObj=udpport('datagram','IPV4','LocalPort',round(portField.Value));
                udpMessage=''; setLampState('●  UDP 只读遥测','ok');
                runText.Text='实时'; runText.FontColor=P.green;
            catch ME
                running=false; udpMessage=ME.message; setLampState('●  UDP 端口启动失败','err');
                runText.Text='错误'; runText.FontColor=P.red;
                updateMotionButtons();
                return;
            end
        else
            udpObj=[]; setLampState('●  演示数据源 · 正常','ok');
            runText.Text='演示'; runText.FontColor=P.orange;
        end
        currentMode=desired; running=true;
        if strcmp(desired,'demo')
            originPanel.Visible='off'; left.RowHeight=localRows;
            leaderDrop.Enable='on'; followerDrop.Enable='on'; dx.Enable='on'; dy.Enable='on'; dyaw.Enable='on';
            pairCaption.Text='虚拟跟随';
            pairInfo.Text='选择主机和车辆后点击“应用关系”；修正量只生效一次。';
            sceneModeText.Text='╍  跟随连线'; sceneModeText.FontColor=P.orange;
            summaryNote.Text='演示数据 · 增量同步';
            applySceneLimits();
            viewDrop.Items={'自由三维视角','俯视 XY','侧视 XZ','跟随主机'};
        else
            left.RowHeight(7)={164}; originPanel.Visible='on';
            leaderDrop.Enable='on'; followerDrop.Enable='on'; dx.Enable='off'; dy.Enable='off'; dyaw.Enable='off';
            pairCaption.Text='关系备注';
            pairInfo.Text='实时模式只记录关系备注，各设备仍按自身遥测显示。';
            sceneModeText.Text='◆  小车当前位置'; sceneModeText.FontColor=P.green;
            viewDrop.Items={'自由三维视角','俯视 XY','侧视 XZ'};
            viewDrop.Value='自由三维视角';
            summaryOffset.Text='修正量     实时模式不可用';
        end
        if changed
            setDeviceColumns(strcmp(currentMode,'udp'));
            resetSceneCamera();
        end
        if strcmp(currentMode,'udp')
            loadOriginEditor();
            changeLiveCoordView([],[]);
        end
        updateMotionButtons();
    end

    function pauseRun(~,~)
        running=false; setLampState('●  数据刷新暂停','warn');
        runText.Text='已暂停'; runText.FontColor=P.orange;
        updateMotionButtons();
    end

    function setDeviceColumns(isLive)
        if isLive
            deviceList.ColumnName={'设备','类型','状态','原点'};
            deviceList.ColumnWidth={'1x',46,44,44};
            deviceList.Data=cell(0,4);
        else
            deviceList.ColumnName={'设备','类型','状态'};
            deviceList.ColumnWidth={'1x',62,54};
            deviceList.Data=cell(0,3);
        end
        deviceList.ColumnEditable=false;
    end

    function deleteDeviceGraphics(d)
        handles={d.tf,d.path,d.tag,d.target,d.link,d.targetTag,d.poseMarker,d.proj};
        for j=1:numel(handles)
            if isgraphics(handles{j}), delete(handles{j}); end
        end
    end

    function clearDevices()
        ids=keys(devices);
        for k=1:numel(ids)
            deleteDeviceGraphics(devices(ids{k}));
        end
        devices=containers.Map('KeyType','char','ValueType','any');
        offsets=containers.Map('KeyType','char','ValueType','any');
        leaders=containers.Map('KeyType','char','ValueType','char');
        liveLinks=containers.Map('KeyType','char','ValueType','char');
        demoMotion=containers.Map('KeyType','char','ValueType','any');
        dx.Value=0; dy.Value=0; dyaw.Value=0;
        rosterKeys={}; selectedID='';
        deviceList.Data=cell(0,3); pairTable.Data=cell(0,3);
        telemetry.Data=cell(6,2);
    end

    function timerError(~,event)
        try
            setLampState('●  刷新异常','err');
            fprintf(2,'Digital twin timer: %s\n',event.Data.Message);
        catch
        end
    end

    function closeApp(~,~)
        if recording || takeUnsaved
            choice=uiconfirm(fig,'还有未保存的轨迹录制。','关闭程序',...
                'Options',{'保存并关闭','放弃并关闭','取消'},'DefaultOption',1,'CancelOption',3);
            if strcmp(choice,'取消'), return; end
            if strcmp(choice,'保存并关闭')
                if recording, stopRecording([],[]); end
                if takeUnsaved, saveRecording([],[]); end
                if takeUnsaved, return; end
            end
        end
        try, stop(tm); delete(tm); catch, end
        udpObj=[];
        if isvalid(fig), delete(fig); end
    end
end

function offset=cameraPanOffset(position,target,upVector,viewAngle,viewportHeight,delta)
% Move the camera and its target equally in screen coordinates.
forward=target-position;
distance=norm(forward);
if distance<=eps
    offset=[0 0 0];
    return;
end
forward=forward/distance;
right=cross(forward,upVector);
if norm(right)<1e-8
    % Choose a nonparallel axis for a camera pointing straight up or down.
    [~,index]=min(abs(forward));
    fallback=zeros(1,3); fallback(index)=1;
    right=cross(forward,fallback);
end
right=right/norm(right);
up=cross(right,forward);
metresPerPixel=2*distance*tand(viewAngle/2)/max(1,viewportHeight);
offset=-metresPerPixel*(delta(1)*right+delta(2)*up);
end

function value=onOff(condition)
if condition, value='on'; else, value='off'; end
end

function index=sampleIndexAtTime(time,target)
% Last sample at or before target, including the last of any tied times.
first=1; last=numel(time); index=0;
while first<=last
    middle=floor((first+last)/2);
    if time(middle)<=target
        index=middle;
        first=middle+1;
    else
        last=middle-1;
    end
end
end

function validateMotionRecording(take)
if ~isstruct(take) || ~isscalar(take) || ...
        ~all(isfield(take,{'format','version','duration','tracks'})) || ...
        ~isequal(take.format,'AirGroundTwin.MotionTracks') || ~isequal(take.version,1)
    error('AirGroundTwin:RecordingFormat','录制文件格式或版本不匹配。');
end
validateattributes(take.duration,{'double'},{'real','finite','scalar','nonnegative'});
tracks=take.tracks;
if ~isstruct(tracks) || isempty(tracks) || ~isvector(tracks) || ...
        ~all(isfield(tracks,{'id','kind','time','xyzLocal','yawRad','worldShift'}))
    error('AirGroundTwin:RecordingFormat','录制文件缺少设备轨迹。');
end
ids=cell(1,numel(tracks));
for j=1:numel(tracks)
    track=tracks(j);
    if ~ischar(track.id) || ~isrow(track.id) || isempty(track.id) || ...
            ~ischar(track.kind) || ~ismember(track.kind,{'uav','ugv'})
        error('AirGroundTwin:RecordingFormat','录制文件中存在无效的设备信息。');
    end
    ids{j}=track.id;
    validateattributes(track.time,{'double'},{'real','finite','nonempty','column','nonnegative'});
    validateattributes(track.xyzLocal,{'double'},{'real','finite','size',[numel(track.time) 3]});
    validateattributes(track.yawRad,{'double'},{'real','finite','size',[numel(track.time) 1]});
    if any(diff(track.time)<0) || track.time(end)>take.duration
        error('AirGroundTwin:RecordingFormat','轨迹时间超出录制时长，或时间顺序不正确。');
    end
    if ~isempty(track.worldShift)
        validateattributes(track.worldShift,{'double'},{'real','finite','size',[1 3]});
        if any(~isfinite(track.xyzLocal+track.worldShift),'all')
            error('AirGroundTwin:RecordingFormat','统一坐标超出数值范围。');
        end
    end
end
if numel(unique(ids))~=numel(ids)
    error('AirGroundTwin:RecordingFormat','录制文件中存在重复的设备 ID。');
end
end

function state=demoIncrementLocal(state,syntheticPose,correction)
% Self-contained update for the synthetic visualization only.
syntheticPose=reshape(double(syntheticPose),1,3);
correction=reshape(double(correction),1,3);
wrap=@(x)mod(x+180,360)-180;
if isempty(state)
    state.prevLeader=syntheticPose;
    state.prevCorrection=[0 0 0];
    state.carPose=syntheticPose+[3 0 0];
    state.leaderDistance=0;
    state.carDistance=0;
    state.lastStep=[0 0 0];
end
change=syntheticPose-state.prevLeader;
change(3)=wrap(change(3));
edit=correction-state.prevCorrection;
step=change+edit;
state.carPose=state.carPose+step;
state.carPose(3)=wrap(state.carPose(3));
state.leaderDistance=state.leaderDistance+hypot(change(1),change(2));
state.carDistance=state.carDistance+hypot(step(1),step(2));
state.prevLeader=syntheticPose;
state.prevCorrection=correction;
state.lastStep=step;
end
