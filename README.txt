DuckPacket v27 - Anh trong lesson va cau hoi  (CHUA BIEN DICH)

MOI:  lib/course_image.dart (ImageStore + widget CourseImage: cham de phong to)
      assets/courses/encor/images/README.txt, assets/courses/ccba/images/README.txt (de thu muc ton tai)
      samples/image_sample.zip (JSON + png + svg, chi de import thu qua Courses)
DE:   pubspec.yaml (them 2 thu muc images vao assets -> chay flutter pub get)
      lib/import_service.dart, lib/library.dart, lib/learn_tab.dart, lib/game_session_screen.dart, lib/exam_screen.dart
XOA:  khong
GHI CHU: ZIP NAY GOM LUON CA V26 (lesson_check.dart, lesson_diagram.dart, models.dart, samples/diagram_gate_sample.json) + V27. Giai nen de len la du.

JSON: the lesson hoac cau hoi them  "image": "ten.png"  hoac  "image": "https://..."
Import: Courses -> ADD JSON FILES -> chon .zip (JSON + anh) hoac chon json va cac file anh cung luc.
ENCOR/CCBA dong goi san: dat anh vao assets/courses/<encor|ccba>/images/ (dung ten file, phan biet hoa thuong).
Anh import KHONG nam trong Backup: sau Restore hay import lai zip.
