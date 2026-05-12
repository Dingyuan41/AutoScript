# Obsidian 笔记多电脑同步指南

本指南帮助你跨多台电脑同步Obsidian笔记。

---

## 快速开始

### 日常使用

```bash
# 进入笔记目录
cd ~/Documents/ObsidianNotes

# 运行同步脚本
./sync.sh
```

脚本提供交互式菜单，按提示操作即可。

---

## 新电脑首次设置

### 1. 安装 Git

**macOS:**
```bash
xcode-select --install
```

**Windows:**
下载安装 [Git for Windows](https://git-scm.com/download/win)

**Linux:**
```bash
sudo apt install git  # Ubuntu/Debian
sudo dnf install git  # Fedora
```

### 2. 配置 Git 用户信息

```bash
git config --global user.name "你的名字"
git config --global user.email "你的邮箱"
```

### 3. 生成 SSH 密钥

```bash
# 生成密钥
ssh-keygen -t rsa -b 4096 -C "你的邮箱"

# 查看公钥
cat ~/.ssh/id_rsa.pub
```

### 4. 添加 SSH 密钥到 GitHub

1. 复制上面命令显示的公钥（以 `ssh-rsa` 开头）
2. 访问 https://github.com/settings/keys
3. 点击 **New SSH key**
4. 粘贴公钥，保存

### 5. 克隆仓库

```bash
# 克隆到本地
git clone git@github.com:Dingyuan41/ObsidianNotes.git

# 进入目录
cd ObsidianNotes
```

### 6. 测试同步脚本

```bash
./sync.sh
```

---

## 同步脚本使用说明

### 命令行模式

```bash
# 推送本地更改到GitHub
./sync.sh push

# 推送并指定提交信息
./sync.sh push "添加新笔记"

# 从GitHub拉取更新
./sync.sh pull

# 智能同步（自动判断推送或拉取）
./sync.sh auto

# 部分同步（只同步指定文件夹）
./sync.sh partial AI_Notes
```

### 交互式菜单

直接运行 `./sync.sh` 会显示菜单：

```
=====================================
    Obsidian 笔记同步工具
=====================================

1) 推送本地更改到GitHub
2) 从GitHub拉取更新
3) 智能同步 (自动判断)
4) 部分同步 (指定文件夹)
5) 查看状态
6) 退出
```

### 部分同步

当你只想同步某个子文件夹（如 `AI_Notes`），而不影响其他文件夹时：

**命令行方式：**
```bash
./sync.sh partial AI_Notes
```

**交互式菜单：**
选择 `4) 部分同步`，然后输入文件夹名。

**适用场景：**
- 只在某个文件夹做了修改，想单独上传
- 其他文件夹有未完成的工作，暂时不想同步
- 想保持提交历史清晰，按文件夹分类提交

### 工作流程建议

**在一台电脑上工作完成后：**
```bash
./sync.sh push
```

**切换到另一台电脑开始工作前：**
```bash
./sync.sh pull
```

**不确定时：**
```bash
./sync.sh auto
```

---

## 常见问题

### 推送时提示 "Permission denied"

**原因：** SSH 密钥未正确配置

**解决：**
1. 检查是否有SSH密钥：`ls ~/.ssh/id_rsa.pub`
2. 如果没有，重新生成并添加到GitHub
3. 测试连接：`ssh -T git@github.com`

### 拉取时出现冲突

**原因：** 两台电脑修改了同一个文件

**解决：**
1. 查看冲突文件：`git status`
2. 手动编辑冲突文件，解决冲突标记（`<<<<<<<`, `=======`, `>>>>>>>`）
3. 提交解决后的文件：
   ```bash
   git add .
   git commit -m "解决冲突"
   ./sync.sh push
   ```

### 想撤销本地未提交的更改

```bash
# 撤销所有未提交的更改（危险操作！）
git checkout -- .

# 或者查看哪些文件被修改
git status
```

### 想查看历史版本

```bash
# 查看提交历史
git log --oneline

# 查看某个文件的修改历史
git log --oneline -- 文件名
```

### 忘记是否已同步

```bash
# 查看状态
./sync.sh
# 然后选择 4) 查看状态
```

---

## 注意事项

1. **频繁同步**：养成习惯，开始工作前拉取，结束工作后推送
2. **避免同时编辑**：尽量不要在两台电脑同时编辑同一文件
3. **定期备份**：GitHub就是备份，确保经常推送
4. **提交信息**：写有意义的提交信息，方便追踪更改

---

## 一键同步（可选）

如果想要更快捷的方式，可以在shell配置文件中添加别名：

**macOS/Linux (~/.zshrc 或 ~/.bashrc):**
```bash
alias note='cd ~/Documents/ObsidianNotes && ./sync.sh'
```

之后只需运行 `note` 即可进入目录并打开同步菜单。