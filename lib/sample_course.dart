// sample_course.dart  JSON mẫu: 10 dạng câu, mọi loại thẻ, ảnh, lesson_ref, *_en, extends, glossary.
// "image": tên file (đặt chung zip với JSON) hoặc URL https.
const String kSampleJson = r'''
{
 "course_id": "sample_full",
 "course_title": "Mẫu đầy đủ",
 "chapters": [
  {
   "chapter_id": "sample_ch1",
   "chapter_title": "3.0 Infrastructure",
   "nodes": [
    {
     "node_id": "sample_ospf",
     "node_title": "OSPF",
     "icon": "router.svg",
     "questions": [
      {
       "type": "multiple_choice",
       "prompt": "LSA Type 2 do router nào tạo?",
       "explanation": "DR tạo Network LSA.",
       "prompt_en": "Which router originates a Type 2 LSA?",
       "explanation_en": "The DR originates the Network LSA.",
       "options": [
        "DR",
        "ABR",
        "ASBR"
       ],
       "options_en": [
        "DR",
        "ABR",
        "ASBR"
       ],
       "correct_answer": "DR",
       "lesson_ref": 1,
       "image": "sample_topology.png"
      },
      {
       "type": "multi_select",
       "prompt": "Chọn hai giá trị phải khớp để lập neighbor OSPF.",
       "explanation": "Hello/Dead timer và Area ID phải khớp.",
       "options": [
        "Hello/Dead timer",
        "Area ID",
        "Router ID",
        "Hostname"
       ],
       "correct_answers": [
        "Hello/Dead timer",
        "Area ID"
       ],
       "image": "https://raw.githubusercontent.com/LVKhoaGH/duck_packet/main/assets/mascot/hero_idle_0.png"
      },
      {
       "type": "reorder",
       "prompt": "Sắp xếp các trạng thái neighbor OSPF.",
       "explanation": "Init, 2-Way, ExStart, Full.",
       "prompt_en": "Order the OSPF neighbor states.",
       "items": [
        "Init",
        "2-Way",
        "ExStart",
        "Full"
       ],
       "items_en": [
        "Init",
        "2-Way",
        "ExStart",
        "Full"
       ],
       "correct_order": [
        0,
        1,
        2,
        3
       ]
      },
      {
       "type": "match_pairs",
       "prompt": "Ghép loại LSA với tên.",
       "explanation": "Đây là các LSA cơ bản.",
       "pairs": [
        {
         "left": "Type 1",
         "right": "Router LSA"
        },
        {
         "left": "Type 2",
         "right": "Network LSA"
        },
        {
         "left": "Type 5",
         "right": "AS External LSA"
        }
       ],
       "pairs_en": [
        {
         "left": "Type 1",
         "right": "Router LSA"
        },
        {
         "left": "Type 2",
         "right": "Network LSA"
        },
        {
         "left": "Type 5",
         "right": "AS External LSA"
        }
       ]
      },
      {
       "type": "categorize",
       "prompt": "Phân loại giao thức định tuyến.",
       "explanation": "OSPF và IS-IS là link-state.",
       "pairs": [
        {
         "left": "OSPF",
         "right": "Link-state"
        },
        {
         "left": "IS-IS",
         "right": "Link-state"
        },
        {
         "left": "RIP",
         "right": "Distance vector"
        }
       ]
      },
      {
       "type": "fill_code",
       "prompt": "Điền lệnh bật OSPF process 1.",
       "explanation": "Cú pháp: router ospf <process-id>.",
       "template": "[BLANK] 1",
       "template_en": "[BLANK] 1",
       "options": [
        "router ospf",
        "ip ospf",
        "ospf enable"
       ],
       "correct_answer": "router ospf"
      },
      {
       "type": "show_output",
       "prompt": "Trạng thái của neighbor 2.2.2.2 là gì?",
       "explanation": "Cột State ghi FULL.",
       "output": "Neighbor ID     Pri   State     Dead Time   Address      Interface\n2.2.2.2           1   FULL/DR   00:00:35    10.0.12.2    Gi0/0",
       "options": [
        "FULL",
        "2-WAY",
        "INIT"
       ],
       "correct_answer": "FULL"
      },
      {
       "type": "route_predict",
       "prompt": "Tổng cost đường tốt nhất từ R1 tới R3 là bao nhiêu?",
       "explanation": "10 + 10 = 20, nhỏ hơn 30.",
       "topology": {
        "ratio": 0.55,
        "nodes": [
         {
          "id": "R1",
          "label": "R1",
          "kind": "router",
          "x": 12,
          "y": 50
         },
         {
          "id": "R2",
          "label": "R2",
          "kind": "router",
          "x": 50,
          "y": 20
         },
         {
          "id": "R3",
          "label": "R3",
          "kind": "router",
          "x": 88,
          "y": 50
         }
        ],
        "links": [
         {
          "a": "R1",
          "b": "R2",
          "label": "cost 10"
         },
         {
          "a": "R2",
          "b": "R3",
          "label": "cost 10"
         },
         {
          "a": "R1",
          "b": "R3",
          "label": "cost 30"
         }
        ]
       },
       "correct_answer": "20",
       "accept": [
        "20.0"
       ],
       "unit": "cost"
      },
      {
       "type": "topology_drag",
       "prompt": "Kéo area vào đúng ô.",
       "explanation": "Area 0 là backbone, R2 là ABR.",
       "topology": {
        "ratio": 0.55,
        "nodes": [
         {
          "id": "R1",
          "label": "R1",
          "kind": "router",
          "x": 12,
          "y": 50
         },
         {
          "id": "R2",
          "label": "R2",
          "kind": "router",
          "x": 50,
          "y": 20
         },
         {
          "id": "R3",
          "label": "R3",
          "kind": "router",
          "x": 88,
          "y": 50
         }
        ],
        "links": [
         {
          "a": "R1",
          "b": "R2",
          "label": "cost 10"
         },
         {
          "a": "R2",
          "b": "R3",
          "label": "cost 10"
         },
         {
          "a": "R1",
          "b": "R3",
          "label": "cost 30"
         }
        ],
        "slots": [
         {
          "id": "s1",
          "x": 28,
          "y": 15
         },
         {
          "id": "s2",
          "x": 72,
          "y": 15
         }
        ]
       },
       "labels": [
        "Area 0",
        "Area 1"
       ],
       "answers": {
        "s1": "Area 0",
        "s2": "Area 1"
       }
      },
      {
       "type": "lab",
       "prompt": "Kích hoạt neighbor 10.0.12.2 trong address-family ipv4 và quảng bá mạng 10.1.1.0/24.",
       "explanation": "Khi đã tắt bgp default ipv4-unicast, neighbor chỉ trao đổi route IPv4 sau khi được activate trong address-family ipv4. Lệnh network cũng đặt trong address-family.",
       "lab": {
        "version": 1,
        "use": [
         "bgp",
         "af"
        ],
        "scenario": "R1 (AS 65001) đã có neighbor eBGP 10.0.12.2 (AS 65002) nhưng đã tắt bgp default ipv4-unicast.",
        "topology": {
         "links": [
          {
           "a": "R1:Gi0/0",
           "b": "R2:Gi0/0",
           "label": "10.0.12.0/30"
          }
         ]
        },
        "tasks": [
         {
          "id": "t1",
          "text": "Activate neighbor 10.0.12.2 trong address-family ipv4"
         },
         {
          "id": "t2",
          "text": "Quảng bá 10.1.1.0/24 bằng network trong address-family ipv4"
         }
        ],
        "max_hints": 2,
        "hints": [
         "Vào router bgp 65001 rồi mở address-family ipv4",
         "neighbor ... activate và network ... mask ... đều nằm trong address-family"
        ],
        "allow_help": true,
        "devices": [
         {
          "id": "R1",
          "kind": "router",
          "start_mode": "privileged",
          "config": [
           "hostname R1",
           "!",
           "interface GigabitEthernet0/0",
           " ip address 10.0.12.1 255.255.255.252",
           "!",
           "router bgp 65001",
           " bgp router-id 1.1.1.1",
           " no bgp default ipv4-unicast",
           " neighbor 10.0.12.2 remote-as 65002"
          ],
          "show": [
           {
            "cmd": "show ip bgp summary",
            "default": "BGP router identifier 1.1.1.1, local AS number 65001\nNeighbor        V           AS State/PfxRcd\n10.0.12.2       4        65002 Idle"
           }
          ]
         }
        ],
        "goals": [
         {
          "task": "t1",
          "device": "R1",
          "in": "router bgp 65001 > address-family ipv4",
          "has": [
           "neighbor 10.0.12.2 activate"
          ]
         },
         {
          "task": "t2",
          "device": "R1",
          "in": "router bgp 65001 > address-family ipv4",
          "has": [
           "network 10.1.1.0 mask 255.255.255.0"
          ]
         }
        ],
        "solution": [
         {
          "device": "R1",
          "commands": [
           "router bgp 65001",
           "address-family ipv4",
           "neighbor 10.0.12.2 activate",
           "network 10.1.1.0 mask 255.255.255.0",
           "exit-address-family"
          ]
         }
        ]
       }
      }
     ],
     "lesson": [
      {
       "type": "text",
       "title": "OSPF là gì",
       "body": "OSPF là giao thức định tuyến link-state.",
       "bullets": [
        "Dùng thuật toán SPF",
        "Chia mạng thành các area"
       ],
       "image": "sample_topology.png"
      },
      {
       "type": "flow",
       "title": "Lập neighbor",
       "steps": [
        "Gửi Hello",
        {
         "who": "R1 và R2",
         "do": "đồng bộ LSDB"
        }
       ]
      },
      {
       "type": "code",
       "title": "Bật OSPF",
       "code": "router ospf 1\n network 10.0.0.0 0.255.255.255 area 0",
       "note": "Wildcard mask, không phải subnet mask."
      },
      {
       "type": "compare",
       "title": "OSPF và EIGRP",
       "headers": [
        "",
        "OSPF",
        "EIGRP"
       ],
       "rows": [
        [
         "Loại",
         "Link-state",
         "Advanced distance vector"
        ]
       ]
      },
      {
       "type": "tip",
       "title": "Mẹo",
       "body": "Area 0 là backbone.",
       "image": "https://raw.githubusercontent.com/LVKhoaGH/duck_packet/main/assets/mascot/hero_idle_0.png"
      },
      {
       "type": "warn",
       "title": "Lưu ý",
       "body": "Hello và Dead timer phải khớp nhau."
      },
      {
       "type": "diagram",
       "title": "Topology",
       "diagram": {
        "kind": "topology",
        "ratio": 0.55,
        "nodes": [
         {
          "id": "R1",
          "label": "R1",
          "kind": "router",
          "x": 12,
          "y": 50
         },
         {
          "id": "R2",
          "label": "R2",
          "kind": "router",
          "x": 50,
          "y": 20
         },
         {
          "id": "R3",
          "label": "R3",
          "kind": "router",
          "x": 88,
          "y": 50
         }
        ],
        "links": [
         {
          "a": "R1",
          "b": "R2",
          "label": "cost 10"
         },
         {
          "a": "R2",
          "b": "R3",
          "label": "cost 10"
         },
         {
          "a": "R1",
          "b": "R3",
          "label": "cost 30"
         }
        ]
       },
       "caption": "Ba router"
      },
      {
       "type": "diagram",
       "title": "Xếp tầng",
       "diagram": {
        "kind": "layers",
        "layers": [
         {
          "label": "Overlay",
          "color": "primary"
         },
         {
          "label": "Underlay",
          "sub": "IP network",
          "color": "success"
         }
        ]
       }
      },
      {
       "type": "diagram",
       "title": "Chuỗi",
       "diagram": {
        "kind": "chain",
        "boxes": [
         {
          "label": "Down"
         },
         {
          "label": "Init"
         },
         {
          "label": "2-Way"
         }
        ],
        "arrows": [
         "nhận Hello",
         "thấy Router ID của mình"
        ]
       }
      }
     ]
    }
   ]
  },
  {
   "chapter_id": "sample_ch1",
   "chapter_title": "3.0 Infrastructure",
   "extends": true,
   "nodes": [
    {
     "node_id": "sample_ospf",
     "node_title": "OSPF",
     "icon": "router.svg",
     "questions": [
      {
       "type": "multiple_choice",
       "prompt": "Area backbone của OSPF có số mấy?",
       "explanation": "Backbone là area 0.",
       "options": [
        "0",
        "1",
        "10"
       ],
       "correct_answer": "0",
       "lesson_ref": 5
      }
     ],
     "extends": true
    }
   ]
  }
 ],
 "glossary": [
  {
   "term": "ABR",
   "def": "Router nối nhiều area với nhau.",
   "cmd": "",
   "tag": "OSPF"
  },
  {
   "term": "ASBR",
   "def": "Router đưa route từ bên ngoài vào OSPF.",
   "cmd": "redistribute",
   "tag": "OSPF"
  },
  {
   "term": "DR",
   "def": "Router đại diện trên mạng broadcast.",
   "cmd": "ip ospf priority",
   "tag": "OSPF"
  }
 ]
}
''';
