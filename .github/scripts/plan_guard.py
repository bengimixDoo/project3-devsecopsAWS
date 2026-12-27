"""Chốt chặn an toàn cho Terraform plan trước khi auto-apply trên main.

Đọc file JSON xuất từ `terraform show -json tfplan`, rồi:
  - thống kê số lượng resource thêm mới / cập nhật / thay thế (replace) / xóa (destroy),
  - ghi bảng tóm tắt vào GITHUB_STEP_SUMMARY,
  - nếu có hành động phá hủy (delete hoặc replace) và KHÔNG truyền `--allow-destroy`:
    in annotation ::error và thoát mã 1 để chặn auto-apply, yêu cầu xác nhận thủ công
    qua Actions -> Run workflow -> gõ "apply".
"""
import argparse
import json
import os
import sys


def classify_changes(plan):
    creates, updates, replaces, deletes = [], [], [], []
    for rc in plan.get("resource_changes") or []:
        actions = (rc.get("change") or {}).get("actions") or []
        address = rc.get("address") or "<unknown>"
        if "delete" in actions and "create" in actions:
            replaces.append(address)
        elif "delete" in actions:
            deletes.append(address)
        elif actions == ["create"]:
            creates.append(address)
        elif actions == ["update"]:
            updates.append(address)
    return creates, updates, replaces, deletes


def write_summary(creates, updates, replaces, deletes, allow_destroy):
    destructive = [(("replace", addr) for addr in replaces), (("destroy", addr) for addr in deletes)]
    destructive_rows = [item for group in destructive for item in group]

    lines = [
        "## Terraform plan safety guard",
        "",
        f"Thêm mới: **{len(creates)}** | Cập nhật: **{len(updates)}** | "
        f"Thay thế (replace): **{len(replaces)}** | Xóa (destroy): **{len(deletes)}**",
        "",
    ]
    if destructive_rows:
        mode = "Cho phép (chạy thủ công với confirm=apply)" if allow_destroy else "ĐÃ CHẶN auto-apply"
        lines += [
            f"Trạng thái: **{mode}**",
            "",
            "| Hành động | Resource |",
            "|---|---|",
        ]
        for action, addr in destructive_rows:
            lines.append(f"| `{action}` | `{addr}` |")
    elif creates or updates:
        lines.append("Không có thao tác xóa/thay thế tài nguyên — đủ điều kiện auto-apply.")
    else:
        lines.append("Hạ tầng AWS không có thay đổi nào (0 thêm/sửa/xóa) — bỏ qua bước terraform apply.")

    summary_file = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary_file:
        with open(summary_file, "a", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("plan_json", help="Đường dẫn tới file JSON từ terraform show -json tfplan")
    parser.add_argument(
        "--allow-destroy",
        action="store_true",
        help="Cho phép tiếp tục dù plan có destroy/replace (dùng cho workflow_dispatch thủ công)",
    )
    args = parser.parse_args()

    if not os.path.exists(args.plan_json):
        print(f"::error::Không tìm thấy file plan JSON: {args.plan_json}")
        return 1

    try:
        with open(args.plan_json, encoding="utf-8-sig") as f:
            plan = json.load(f)
    except Exception as exc:
        print(f"::error::Không đọc được file plan JSON: {exc}")
        return 1

    if not isinstance(plan, dict) or "format_version" not in plan:
        print("::error::File plan JSON không đúng định dạng Terraform plan")
        return 1

    creates, updates, replaces, deletes = classify_changes(plan)
    has_changes = bool(creates or updates or replaces or deletes)
    write_summary(creates, updates, replaces, deletes, args.allow_destroy)

    output_file = os.environ.get("GITHUB_OUTPUT")
    if output_file:
        with open(output_file, "a", encoding="utf-8") as f:
            f.write(f"has_changes={'true' if has_changes else 'false'}\n")

    print(
        f"Plan guard: create={len(creates)} update={len(updates)} "
        f"replace={len(replaces)} delete={len(deletes)} has_changes={has_changes}"
    )

    destructive_count = len(replaces) + len(deletes)
    if destructive_count > 0:
        for addr in replaces:
            level = "warning" if args.allow_destroy else "error"
            print(f"::{level} title=Terraform Replace::Tài nguyên sẽ bị thay thế (xóa rồi tạo lại): {addr}")
        for addr in deletes:
            level = "warning" if args.allow_destroy else "error"
            print(f"::{level} title=Terraform Destroy::Tài nguyên sẽ bị xóa: {addr}")

        if not args.allow_destroy:
            print(
                f"::error title=Plan Guard::Chặn auto-apply vì có {destructive_count} tài nguyên "
                'bị xóa/thay thế. Hãy kiểm tra plan rồi chạy thủ công (Actions -> Run workflow -> gõ "apply").'
            )
            return 1

        print("::notice::Cho phép destroy/replace vì đã xác nhận thủ công qua workflow_dispatch.")

    return 0


if __name__ == "__main__":
    sys.exit(main())
