import HcButton from './HcButton.vue'
import HcCard from './HcCard.vue'
import HcDialog from './HcDialog.vue'
import HcFormItem from './HcFormItem.vue'
import HcStatusTag from './HcStatusTag.vue'

export { HcButton, HcCard, HcDialog, HcFormItem, HcStatusTag }

export default {
  install(app) {
    app.component('HcButton', HcButton)
    app.component('HcCard', HcCard)
    app.component('HcDialog', HcDialog)
    app.component('HcFormItem', HcFormItem)
    app.component('HcStatusTag', HcStatusTag)
  },
}
