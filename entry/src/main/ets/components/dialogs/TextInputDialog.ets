@CustomDialog
export struct TextInputDialog {
  controller: CustomDialogController = new CustomDialogController({ builder: TextInputDialog });
  @State value: string = '';
  title: string = '';
  onConfirm: (value: string) => void = () => {};

  build() {
    Column({ space: 12 }) {
      Text(this.title).fontSize(18).fontWeight(FontWeight.Bold);
      TextInput({ placeholder: '请输入名称' })
        .onChange((v: string) => { this.value = v; });
      Row({ space: 16 }) {
        Button('取消').layoutWeight(1).backgroundColor('#ccc')
          .onClick(() => this.controller.close());
        Button('确定').layoutWeight(1)
          .onClick(() => {
            if (this.value.trim().length > 0) {
              this.onConfirm(this.value.trim());
            }
            this.controller.close();
          });
      }.width('100%');
    }
    .padding(20).width('90%');
  }
}
