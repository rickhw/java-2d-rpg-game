# M/A Legend · Godot 4

以 Godot 4.8 和 GDScript 移植。用 Godot 專案管理員匯入這個目錄的 `project.godot`，等素材匯入完成後按 F5。遊戲以 1280 × 768 顯示，每秒更新 60 次。碰撞與事件沿用原版每格 64 像素的座標系統。

在 macOS 也可以從 repo 根目錄執行以下指令。第一次啟動或更換素材後需要重新匯入。

```sh
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path godot --import
"$GODOT" --path godot
```

## 操作

| 按鍵 | 功能 |
| --- | --- |
| WASD 或方向鍵 | 移動、選單選擇 |
| Enter | 攻擊、交談、開寶箱、確認 |
| 空白鍵 | 面向敵人防禦，抓準時機可招架 |
| F 或 J | 發射火球 |
| C | 角色與背包，按 Enter 裝備或使用物品 |
| P | 暫停、繼續 |
| M / V | 全圖、切換小地圖 |
| Esc | 選項、退出交易 |
| T / X / Z / R | 除錯資訊、無敵、重生怪物、重讀地圖 |

從起點往北走到水池，面朝上按 Enter 回復並存檔。從標題選 Load Game 繼續。Godot 使用 `user://save.dat` 和 `user://settings.cfg`，與 Java 的 `save.data`、`config.txt` 分開，兩版不能互讀。

## HD-2D 畫面

![Godot 版森林十字路口](../docs/screenshot/godot-hd2d.png)

- `art/stage.gd` 將每格對應到一個 3D 世界單位，透過 Camera3D 投影角色、樹木和道具，依腳底位置排序。頭目戰會調整鏡頭，讓玩家與敵人同時入鏡。
- `art/ground.gdshader` 混合草地、泥路、石磚、木地板與動態水面。`art/focus.gdshader` 處理遠近景模糊、晝夜色調和提燈、火把等局部照明。介面獨立繪製，不受景深影響。
- `art/atlas.gd` 定義五張 4 × 4 透明圖集的順序。圖集、地表材質和標題圖是本次移植以 imagegen 生成的素材，Java 版仍使用原圖。

## 共用資料

- `assets` 是指向 [Java 資源目錄](../src/main/resources/gtcafe/rpg/assets) 的相對符號連結。請保留整份 repo 的目錄結構，Windows checkout 需支援 symlink。修改共用素材會影響兩個版本。
- `world.gd` 直接讀取 `maps_v2` 的四張地圖及碰撞表，提供地形與小地圖使用。匯出遊戲時需在 Godot 的非資源檔案篩選器加入 `assets/maps_v2/*.txt`。
- `data.gd` 保存從 Java 轉出的初始座標、對話、裝備及怪物數值。調整 Java 程式內的配置後需另行同步。
- `combat.gd` 處理戰鬥和尋路，`controller.gd` 處理輸入、選單與過場，`game.gd` 負責繪製。

## 測試

匯入後在 repo 根目錄執行以下指令。

```sh
"$GODOT" --headless --path godot --script res://test.gd
```

測試使用獨立的暫存檔。移動、格擋和施法使用鍵盤事件。其餘流程會將角色放到指定場景，分段驗證互動、交易、存讀檔、推石、戰鬥與結局。測試不會覆蓋玩家存檔。
