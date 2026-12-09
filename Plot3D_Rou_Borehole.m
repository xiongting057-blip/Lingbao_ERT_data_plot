clear all; clc;

ert_files = {
    'ERT_V1.xlsx', 'Topo_V1.xlsx';
    'ERT_V2.xlsx', 'Topo_V2.xlsx';
    'ERT_V3.xlsx', 'Topo_V3.xlsx';
    'ert-v1.xlsx', 'topo-v1.xlsx';
    'ert-v2.xlsx', 'topo-v2.xlsx';
    'ert-v3.xlsx', 'topo-v3.xlsx';
    'ert-v4.xlsx', 'topo-v4.xlsx';
    'ERT_H1.xlsx', 'Topo_H1.xlsx';
    'ERT_H2.xlsx', 'Topo_H2.xlsx';
    'ERT_H3.xlsx', 'Topo_H3.xlsx';
    'ert-h0.xlsx', 'topo-h0.xlsx';
    'ert-h1.xlsx', 'topo-h1.xlsx';
    'ert-h2.xlsx', 'topo-h2.xlsx';
    'ert-h3.xlsx', 'topo-h3.xlsx';
    'ert-h4.xlsx', 'topo-h4.xlsx'
};

figure;
hold on;

% 自定义配色方案 or matlab配色方案
%     raw_colors = [27,11,114; 29,20,156; 35,29,185; 29,58,198; 38,159,243;
%         125,247,248; 54,238,163; 59,236,39; 18,176,42; 167,240,28; 255,255,49;
%         240,164,21; 255,152,38; 255,31,30; 250,21,17; 176,19,59; 87,12,93] / 255;

    raw_colors = [0    0    0.6;   % 深蓝
    0    0.4  1.0;   % 蓝
    0.3  0.8  1.0;   % 浅蓝/青
    1.0  1.0  0.0;   % 黄
    1.0  0.5  0.0;   % 橙
    0.8  0.0  0.0];  % 红

    num_interp = 256;% 插值到256色
    x_original = linspace(1, num_interp, size(raw_colors, 1));
    x_interp = 1:num_interp;
    r_interp = interp1(x_original, raw_colors(:,1), x_interp, 'pchip');
    g_interp = interp1(x_original, raw_colors(:,2), x_interp, 'pchip');
    b_interp = interp1(x_original, raw_colors(:,3), x_interp, 'pchip');
    smooth_colormap = [r_interp', g_interp', b_interp'];
colormap(smooth_colormap);% 应用 colormap 
% cmap = jet(256);
% soft_jet = cmap .^ 1.5;  % 通过幂函数调低亮度对比
% colormap(soft_jet);

xlabel('m');
ylabel('m');
zlabel('m');
grid on;
box on;
% axis equal;

for i = 1:size(ert_files, 1)
    ert_file = ert_files{i,1};
    topo_file = ert_files{i,2};

    % 判断是纵剖面数据（X固定）
    if contains(lower(ert_file), {'ert_v', 'ert-v'})
        % 读取数据
        ert_data = xlsread(ert_file);
        terrain_data = xlsread(topo_file);

        ert_x = ert_data(:,1);
        ert_y = ert_data(:,2);
        ert_z = ert_data(:,3)/2; % 修正深度
        ert_rou = ert_data(:,4);

        terrain_x = terrain_data(:,1);
        terrain_y = terrain_data(:,2);
        terrain_z = terrain_data(:,3);

        % 深度转为高程
        corrected_z = zeros(length(ert_z),1);
        for k = 1:length(ert_z)
            distances = sqrt((terrain_x - ert_x(k)).^2 + (terrain_y - ert_y(k)).^2);
            [~, idx] = min(distances);
            corrected_z(k) = terrain_z(idx) - ert_z(k);
        end

        % 插值
        yq = linspace(min(ert_y), max(ert_y), 300);
        zq = linspace(min(corrected_z), max(corrected_z), 150);
        [Yq, Zq] = meshgrid(yq, zq);
        Vq = griddata(ert_y, corrected_z, log(ert_rou), Yq, Zq, 'natural');
        Xq = ert_x(1) * ones(size(Yq));

    elseif contains(lower(ert_file), {'ert_h', 'ert-h'})
        % 横剖面数据（Y固定）
        ert_data = xlsread(ert_file);
        terrain_data = xlsread(topo_file);

        ert_x = ert_data(:,1);
        ert_y = ert_data(:,2);
        ert_z = ert_data(:,3)/2;
        ert_rou = ert_data(:,4);

        terrain_x = terrain_data(:,1);
        terrain_y = terrain_data(:,2);
        terrain_z = terrain_data(:,3);

        corrected_z = zeros(length(ert_z),1);
        for k = 1:length(ert_z)
            distances = sqrt((terrain_x - ert_x(k)).^2 + (terrain_y - ert_y(k)).^2);
            [~, idx] = min(distances);
            corrected_z(k) = terrain_z(idx) - ert_z(k);
        end

        xq = linspace(min(ert_x), max(ert_x), 100);
        zq = linspace(min(corrected_z), max(corrected_z), 100);
        [Xq, Zq] = meshgrid(xq, zq);
        Vq = griddata(ert_x, corrected_z, log(ert_rou), Xq, Zq, 'natural');
        Yq = ert_y(1) * ones(size(Xq));
    else
        continue; % 不符合命名规则则跳过
    end

    % ✅ 屏蔽地表以上数据
    for r = 1:numel(Zq)
        x_now = Xq(r);
        y_now = Yq(r);
        z_now = Zq(r);

        distances = sqrt((terrain_x - x_now).^2 + (terrain_y - y_now).^2);
        [~, idx_min] = min(distances);
        surface_z = terrain_z(idx_min);

        if z_now > surface_z
            Vq(r) = NaN;
        end
    end

    % 绘制剖面图
    surf(Xq, Yq, Zq, Vq, 'EdgeColor', 'none','FaceAlpha', 0.6);
end

caxis([prctile(Vq(:),1) prctile(Vq(:),99)]); % 去掉极端值

% 美化坐标轴
ax = gca;

% 设置字体和字号
ax.FontName = 'Times New Roman';
ax.FontSize = 12;

% 设置坐标轴标签
xlabel('X (m)', 'FontSize', 14);
ylabel('Y (m)', 'FontSize', 14);
zlabel('Elevation (m)', 'FontSize', 14);

% 设置坐标轴线宽
ax.LineWidth = 1.5;

% 设置网格线
ax.GridColor = [0.5 0.5 0.5];
ax.GridAlpha = 0.3;
ax.GridLineStyle = '-';

% 设置背景色
ax.Color = [0.95 0.95 0.95];

% % 设置颜色条
% cb = colorbar;
% cb.Label.String = 'log(\rho) (\Omega\cdotm)';
% cb.Label.FontSize = 12;
% cb.Label.FontWeight = 'bold';

% 设置视角
view(-30, 30);

% 设置坐标轴范围
axis tight;
% axis([60 130 0 125 850 900])

% 绘制钻孔数据
hold on;
axis off;
% 定义文件列表
files = {'钻孔1.xlsx', '钻孔2.xlsx', '钻孔3.xlsx', ...
         '钻孔4.xlsx', '钻孔5.xlsx', '钻孔6.xlsx', ...
         '钻孔7.xlsx', '钻孔8.xlsx', '钻孔9.xlsx'};

% 初始化存储所有数据的矩阵
allData = [];

% 循环读取每个文件
for i = 1:length(files)
    % 检查文件是否存在
    if exist(files{i}, 'file')
        % 读取Excel文件
        data = readtable(files{i});
        
        % 确保数据格式正确（X,Y,Z,S）
        if size(data, 2) == 4
            % 添加到总数据中
            allData = [allData; table2array(data)];
        else
            warning(['文件 ' files{i} ' 的数据格式不正确，已跳过']);
        end
    else
        warning(['文件 ' files{i} ' 不存在，已跳过']);
    end
end

% 检查是否读取到数据
if isempty(allData)
    error('没有读取到任何有效数据');
end

% 提取各列数据
X = allData(:,1);
Y = allData(:,2);
Z = allData(:,3);
S = allData(:,4);

% 定义地层种类和对应的颜色
strata_types = unique(S);
colors = jet(length(strata_types)); % 使用jet色图，每种地层一个颜色
legend_labels = cell(length(strata_types), 1);

% 自定义更真实的地层颜色
custom_colors = containers.Map('KeyType', 'double', 'ValueType', 'any');
custom_colors(1) = [0.993, 0.906, 0.144];  
custom_colors(2) = [0.134, 0.658, 0.518];
custom_colors(3) = [0.254, 0.265, 0.530];
custom_colors(4) = [0.267, 0.005, 0.329];  

% 创建图形
% figure('Color', 'white', 'Position', [100, 100, 900, 700]);
hold on;

% 为每种地层绘制散点
for i = 1:length(strata_types)
    idx = (S == strata_types(i));
    color = custom_colors(strata_types(i));
    scatter3(X(idx), Y(idx), Z(idx), 30, color, 'filled');
    legend_labels{i} = ['地层 ' num2str(strata_types(i))];
end


% 优化显示
axis equal;
rotate3d on;
hold off;

% 保存图像
view(-55, 25);  % 根据你的数据特点调整角度
% 设置图形尺寸以提高导出分辨率
set(gcf, 'Units', 'inches', 'Position', [1, 1, 12, 8]);  % 12×8英寸画布
set(gcf, 'PaperUnits', 'inches');
set(gcf, 'PaperPosition', [0 0 12 8]);
% 去掉边距，放大图像填充区域
outerpos = ax.OuterPosition;
ti = ax.TightInset;
left = outerpos(1) + ti(1);
bottom = outerpos(2) + ti(2);
ax_width = outerpos(3) - ti(1) - ti(3);
ax_height = outerpos(4) - ti(2) - ti(4);
ax.Position = [left bottom ax_width ax_height];
% 保存为高分辨率 PNG 图片
print(gcf, 'ERT_Borehole_Visualization', '-dpng', '-r300');  