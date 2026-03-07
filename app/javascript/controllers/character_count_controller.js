// Phase 3: Stimulus コントローラーの例
//
// Stimulus の3つの原則:
//   1. targets: DOM 要素を JavaScript で扱う (document.querySelector の代わり)
//   2. values: HTML から設定値を受け取る
//   3. actions: イベントと関数をデータ属性で接続する
//
// 使い方:
//   <div data-controller="character-count" data-character-count-max-value="2000">
//     <textarea data-character-count-target="input" data-action="input->character-count#update"></textarea>
//     <span data-character-count-target="count"></span>
//   </div>

import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "count"]
  static values = { max: { type: Number, default: 2000 } }

  connect() {
    // コントローラーが DOM に接続されたとき (ページロード・Turbo 遷移後) に実行
    this.update()
  }

  update() {
    const current = this.inputTarget.value.length
    const remaining = this.maxValue - current

    this.countTarget.textContent = `残り ${remaining} 文字`

    // 50文字を切ったら赤くする
    this.countTarget.classList.toggle("text-red-500", remaining < 50)
    this.countTarget.classList.toggle("text-gray-400", remaining >= 50)
  }
}
