# ============================================================================
# 智能磁盘管家构建环境 Dockerfile
# 用于创建一致的构建和测试环境
# ============================================================================

# 使用官方 .NET 8 SDK 作为构建基础镜像
FROM mcr.microsoft.com/dotnet/sdk:8.0-windowsservercore-ltsc2022 AS build-env

# 设置工作目录
WORKDIR /app

# 设置环境变量
ENV DOTNET_CLI_TELEMETRY_OPTOUT=1
ENV DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
ENV NUGET_XMLDOC_MODE=skip

# 安装构建工具和依赖
SHELL ["powershell", "-Command", "$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue';"]

# 安装 Windows SDK
RUN Invoke-WebRequest -Uri 'https://go.microsoft.com/fwlink/?linkid=2196127' -OutFile 'winsdksetup.exe'; \
    Start-Process -FilePath 'winsdksetup.exe' -ArgumentList '/quiet', '/installpath', 'C:\\WinSDK' -Wait; \
    Remove-Item 'winsdksetup.exe'

# 安装 Git
RUN Invoke-WebRequest -Uri 'https://github.com/git-for-windows/git/releases/latest/download/Git-2.42.0.2-64-bit.exe' -OutFile 'git-installer.exe'; \
    Start-Process -FilePath 'git-installer.exe' -ArgumentList '/VERYSILENT', '/NORESTART' -Wait; \
    Remove-Item 'git-installer.exe'

# 安装 PowerShell 核心
RUN Invoke-WebRequest -Uri 'https://github.com/PowerShell/PowerShell/releases/latest/download/PowerShell-7.3.8-win-x64.msi' -OutFile 'powershell.msi'; \
    Start-Process msiexec.exe -ArgumentList '/i', 'powershell.msi', '/quiet', '/norestart' -Wait; \
    Remove-Item 'powershell.msi'

# 安装 NSIS（用于创建安装包）
RUN Invoke-WebRequest -Uri 'https://downloads.sourceforge.net/nsis/nsis-3.09-setup.exe' -OutFile 'nsis-setup.exe'; \
    Start-Process -FilePath 'nsis-setup.exe' -ArgumentList '/S' -Wait; \
    Remove-Item 'nsis-setup.exe'

# 复制项目文件
COPY *.csproj ./
COPY *.props ./
COPY *.targets ./
COPY NuGet.Config ./

# 恢复 NuGet 包
RUN dotnet restore --verbosity minimal

# 复制源代码
COPY . ./

# 设置构建参数
ARG BUILD_CONFIGURATION=Release
ARG VERSION=1.0.0
ARG RUNTIME=win-x64

# 构建应用程序
RUN dotnet publish \
    --configuration $env:BUILD_CONFIGURATION \
    --runtime $env:RUNTIME \
    --self-contained true \
    --output /app/publish \
    /p:Version=$env:VERSION \
    /p:PublishSingleFile=true \
    /p:PublishTrimmed=true \
    /p:PublishReadyToRun=true \
    /p:IncludeNativeLibrariesForSelfExtract=true \
    --verbosity minimal

# ============================================================================
# 运行时阶段（可选，用于测试）
# ============================================================================
FROM mcr.microsoft.com/windows/servercore:ltsc2022 AS runtime

# 设置工作目录
WORKDIR /app

# 复制构建产物
COPY --from=build-env /app/publish .

# 健康检查
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD powershell -Command "if (Test-Path 'SmartDiskManager.exe') { exit 0 } else { exit 1 }"

# 设置入口点
ENTRYPOINT ["SmartDiskManager.exe"]

# ============================================================================
# 构建脚本镜像（用于 CI/CD）
# ============================================================================
FROM build-env AS ci-build

# 安装额外的工具
RUN choco install -y reportgenerator.portable
RUN dotnet tool install --global dotnet-sonarscanner
RUN dotnet tool install --global dotnet-reportgenerator-globaltool

# 复制构建脚本
COPY build.ps1 ./
COPY *.nsi ./

# 设置构建环境
ENV PATH="C:\\Program Files\\Git\\bin;C:\\Program Files (x86)\\NSIS;${PATH}"

# 默认命令
CMD ["powershell", "-File", "build.ps1"]

# ============================================================================
# 多平台构建脚本
# ============================================================================

# 构建脚本示例：
# docker build --target build-env -t smartdiskmanager-build .
# docker run --rm -v ${PWD}/artifacts:/app/artifacts smartdiskmanager-build
#
# 或者使用 docker-compose：
# docker-compose -f docker-compose.build.yml up