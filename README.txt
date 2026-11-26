DuckPacket v20 - ghep JSON bang "extends"
DE: lib/models.dart, lib/library.dart, lib/tracks.dart   MOI: samples/extends_sample.json (chi de import thu)
Cach dung (file thu hai, field tuy chon, JSON cu khong doi):
  chapter: "extends": true + cung chapter_id  -> tiep noi chuong da co (tieu de chuong lay tu file dau)
  node:    "extends": true + cung node_id     -> cau hoi va the lesson duoc NOI THEM vao node do
  node moi (id moi, khong extends) trong chuong extends -> them node moi vao cuoi chuong
- Khong phu thuoc thu tu import: chuong thuong giu cho, chuong extends ap sau theo thu tu danh sach.
- Chuong extends ma khong co chuong goc -> hien nhu chuong thuong (o cuoi).
- Cau trung (cung type + prompt) voi cau da co trong node goc bi bo qua.
- Tien do khong mat vi qid tinh tu noi dung cau.
- Khoa ENCOR/CCBA dong goi: cac file trong assets/courses/<id>/ cung duoc ghep (thu tu theo ten file).
Chua bien dich. Dung han app, chay lai.
