#!/usr/bin/env python3
"""Generate luci-app-wit-switch Arabic PO from JS msgids."""
import re
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
JS = ROOT / "luci-app-wit-switch/htdocs/luci-static/resources/view/network/wit_switch.js"
OUT = ROOT / "luci-app-wit-switch/po/ar/wit-switch.po"

# OpenWrt base.ar terms (verified on 192.168.1.45 with luci.main.lang=ar).
BASE = {
    "Actions": "إجراءات",
    "Add VLAN": "أضف VLAN",
    "Bridge": "الجسر",
    "Cancel": "الغاء",
    "Delete": "احدف",
    "Destination": "وجهة",
    "Destination port": "بوابة الوجهة",
    "disabled": "معطل",
    "Down": "معطل",
    "enabled": "مفعَّل",
    "Forward delay": "تأخير آجل",
    "Label": "ملصق",
    "Port": "المنفذ",
    "Priority": "الأولوية",
    "Settings": "الاعدادات",
    "Source": "مصدر",
    "Source port": "منفذ المصدر",
    "TX": "بث",
    "Unknown": "مجهول",
    "Up": "مفعَّل",
    "VLAN ID": "معرف VLAN",
    "Warning": "تحذير",
    "Network": "شبكة الاتصال",
    "Remove": "نزع",
    "Enable": "شغل",
    "Broadcast": "بث",
    "Status": "الحالة",
    "Save": "إحفظ",
    "optional": "خياري",
    "Interface": "واجهه",
    "Firewall": "جدار الحماية",
    "Traffic": "حركة المرور",
    "Limit": "حد",
    "Description": "الوصف",
    "Name": "اسم",
    "Type": "نوع",
    "Mode": "وضع",
    "Active": "نشط",
    "Error": "خطأ",
    "Monitor": "مراقب",
    "Save & Apply": "حفظ وتطبيق",
    "Add": "أضف",
    "Edit": "تحرير",
    "Configuration": "التكوين",
    "Access Point Isolation": "عزل نقطة الوصول",
    "Bridge VLAN filtering": "فلترة الجسر بالشبكة المحلية الافتراضية",
    "Mirror source port": "مرآة مصدر البوابة",
    "Mirror monitor port": "منفذ شاشة المرآة",
    "Port isolation": "عزل المنافذ",
}

# App-specific Arabic (aligned with USER-GUIDE.ar.md and OpenWrt style).
AR = {
    **BASE,
    "Wit-Switch": "المحول الذكي",
    "Access": "وصول",
    "Add mirror": "أضف مرآة",
    "Adjust Priority and timers if needed (values are centiseconds: 1500 = 15 s). Click Apply STP.":
        "عدّل الأولوية والمؤقتات عند الحاجة (القيم بالسنتي ثانية: 1500 = 15 ث). انقر تطبيق STP.",
    "Admin": "إداري",
    "Admin up": "تشغيل إداري",
    "Age": "العمر",
    "All other ports block rogue DHCP replies. Click Apply DHCP guard.":
        "تحظر جميع المنافذ الأخرى ردود DHCP غير المصرّح بها. انقر تطبيق حارس DHCP.",
    "Apply DHCP guard": "تطبيق حارس DHCP",
    "Apply IGMP settings": "تطبيق إعدادات IGMP",
    "Apply LLDP": "تطبيق LLDP",
    "Apply STP": "تطبيق STP",
    "Apply anyway": "تطبيق على أي حال",
    "Apply isolation": "تطبيق العزل",
    "Apply limit": "تطبيق الحد",
    "Apply port admin": "تطبيق إدارة المنافذ",
    "Apply storm control": "تطبيق التحكم في عواصف البث",
    "Assign at least one port (Access or Trunk) for each VLAN before saving.":
        "عيّن منفذاً واحداً على الأقل (وصول أو Trunk) لكل VLAN قبل الحفظ.",
    "Assign at least one port per VLAN, then click Save & Apply at the page bottom.":
        "عيّن منفذاً واحداً على الأقل لكل VLAN، ثم انقر حفظ وتطبيق في أسفل الصفحة.",
    "Both": "كلاهما",
    "Bring WAN port admin down? This may disconnect access to the router.":
        "إيقاف تشغيل منفذ WAN إدارياً؟ قد ينقطع وصولك إلى الراوتر.",
    "Broadcast Storm Control": "التحكم في عواصف البث",
    "Burst kB": "الاندفاع kB",
    "Chassis ID": "معرّف الهيكل",
    "Check Admin up for ports that should be active; uncheck to bring a port administratively down.":
        "فعّل «تشغيل إداري» للمنافذ النشطة؛ أزل التفعيل لإيقاف المنفذ إدارياً.",
    "Check Isolated for ports on %s that must not exchange traffic with other bridge ports.":
        "فعّل «معزول» للمنافذ على %s التي لا يجب أن تتبادل حركة مع منافذ الجسر الأخرى.",
    "Check Limit broadcast for ports that need storm protection.":
        "فعّل «حد البث» للمنافذ التي تحتاج حماية من عواصف البث.",
    "Choose source port, destination (monitor) port, and direction, then click Add mirror.":
        "اختر منفذ المصدر ومنفذ الوجهة (المراقبة) والاتجاه، ثم انقر أضف مرآة.",
    "Click Apply isolation. Isolated ports can still use hairpin on the same port if the driver allows it.":
        "انقر تطبيق العزل. قد تظل المنافذ المعزولة تستخدم hairpin على نفس المنفذ إذا سمح برنامج التشغيل.",
    "Click Apply port admin. Avoid disabling wan or your only management port without alternate access.":
        "انقر تطبيق إدارة المنافذ. تجنّب تعطيل wan أو منفذ الإدارة الوحيد دون طريقة وصول بديلة.",
    "Click Refresh neighbors to update the table after links come up.":
        "انقر تحديث الجيران لتحديث الجدول بعد اكتمال الروابط.",
    "Confirm VLAN changes": "تأكيد تغييرات VLAN",
    "Connect your analyzer PC to the destination port. Click × to remove a mirror.":
        "وصّل جهاز التحليل بالمنفذ الوجهة. انقر × لإزالة المرآة.",
    "DHCP Guard (rogue server block)": "حارس DHCP (حظر الخوادم غير المصرّح بها)",
    "DHCP guard applied.": "تم تطبيق حارس DHCP.",
    "DHCP guard failed: %s": "فشل حارس DHCP: %s",
    "DHCP guard: %s": "حارس DHCP: %s",
    "DHCP guard: unavailable (install kmod-nft-bridge or ebtables)":
        "حارس DHCP: غير متاح (ثبّت kmod-nft-bridge أو ebtables)",
    "DSA driver:": "برنامج تشغيل DSA:",
    "Daemon status:": "حالة الخدمة:",
    "Delete this VLAN from UCI and reload the network?":
        "حذف هذا VLAN من UCI وإعادة تحميل الشبكة؟",
    "Detected:": "المكتشف:",
    "Direction": "الاتجاه",
    "Duplex": "ازدواج",
    "Egress": "صادر",
    "Egress kbit/s": "صادر kbit/s",
    "Enable DHCP guard": "شغّل حارس DHCP",
    "Enable DHCP guard, then mark Trusted only ports where a legitimate DHCP server is connected.":
        "شغّل حارس DHCP، ثم علّم «موثوق» فقط على المنافذ التي يتصل بها خادم DHCP شرعي.",
    "Enable IGMP querier only if no other querier exists on the LAN. Click Apply IGMP settings.":
        "شغّل مستعلم IGMP فقط إذا لم يوجد مستعلم آخر على LAN. انقر تطبيق إعدادات IGMP.",
    "Enable IGMP snooping to reduce multicast flooding on the bridge.":
        "شغّل IGMP snooping لتقليل فيضان البث المتعدد على الجسر.",
    "Enable LLDP, adjust TX interval if needed, click Apply LLDP.":
        "شغّل LLDP، عدّل فترة TX عند الحاجة، انقر تطبيق LLDP.",
    "Enable STP when the bridge may have loops (multiple paths between switches).":
        "شغّل STP عندما قد يحتوي الجسر على حلقات (مسارات متعددة بين أكثر من محول).",
    "Enter a VLAN ID (1–4094) and click Add VLAN to add a column.":
        "أدخل معرف VLAN (1–4094) وانقر أضف VLAN لإضافة عمود.",
    "Enter a display name for each port and click Save labels.":
        "أدخل اسماً ظاهراً لكل منفذ وانقر احفظ التسميات.",
    "Enter a valid VLAN ID (1–4094).": "أدخل معرف VLAN صالحاً (1–4094).",
    "Failed to remove VLAN %s: %s": "فشل إزالة VLAN %s: %s",
    "For each port and VLAN: Access = untagged (client port); Trunk = tagged (uplink to another switch).":
        "لكل منفذ وVLAN: وصول = بدون وسم (منفذ عميل)؛ Trunk = مع وسم (وصلة إلى محول آخر).",
    "Hello time": "وقت Hello",
    "IGMP Snooping": "IGMP Snooping",
    "IGMP querier": "مستعلم IGMP",
    "IGMP settings applied.": "تم تطبيق إعدادات IGMP.",
    "IGMP settings failed: %s": "فشلت إعدادات IGMP: %s",
    "IGMP snooping": "IGMP snooping",
    "IGMP snooping: kernel bridge": "IGMP snooping: جسر النواة",
    "IGMP snooping: unavailable": "IGMP snooping: غير متاح",
    "Ingress": "وارد",
    "Ingress kbit/s": "وارد kbit/s",
    "Isolated": "معزول",
    "Isolation failed: %s": "فشل العزل: %s",
    "L2 Security": "أمان الطبقة الثانية",
    "LLDP Neighbors": "جيران LLDP",
    "LLDP enabled": "LLDP مفعّل",
    "LLDP failed: %s": "فشل LLDP: %s",
    "LLDP refresh failed: %s": "فشل تحديث LLDP: %s",
    "LLDP settings applied.": "تم تطبيق إعدادات LLDP.",
    "Labels appear in Port Status only; they do not rename interfaces or change VLANs.":
        "تظهر التسميات في حالة المنافذ فقط؛ لا تغيّر أسماء الواجهات ولا إعدادات VLAN.",
    "Limit broadcast": "حد البث",
    "Link": "الرابط",
    "Linked": "متصل",
    "Management VLAN": "VLAN الإدارة",
    "Max age": "العمر الأقصى",
    "Mirror delete failed: %s": "فشل حذف المرآة: %s",
    "Mirror failed: %s": "فشلت المرآة: %s",
    "Mirror removed.": "تمت إزالة المرآة.",
    "Neighbor": "جار",
    "No DSA switch ports detected": "لم يُكتشف أي منافذ محول DSA",
    "No VLAN changes to apply.": "لا توجد تغييرات VLAN للتطبيق.",
    "No bridge member ports available": "لا توجد منافذ عضو في الجسر",
    "No link": "لا يوجد رابط",
    "No neighbor": "لا يوجد جار",
    "No per-port rate limits configured": "لا توجد حدود سرعة لكل منفذ",
    "No port changes to apply.": "لا توجد تغييرات على المنافذ للتطبيق.",
    "No port mirrors configured": "لا توجد مرايا منافذ مُعدّة",
    "No ports to configure.": "لا توجد منافذ للإعداد.",
    "No ports to label.": "لا توجد منافذ للتسمية.",
    "No switch ports available": "لا توجد منافذ محول متاحة",
    "No switch ports available for VLAN assignment": "لا توجد منافذ محول لتعيين VLAN",
    "Optional: set Management VLAN to the VLAN ID you use for router access (lockout warnings only; does not change the IP).":
        "اختياري: حدّد VLAN الإدارة إلى معرف VLAN الذي تستخدمه للوصول إلى الراوتر (تحذيرات فقط؛ لا يغيّر عنوان IP).",
    "Optionally set Burst (kB), then click Apply limit. Click × to remove a limit.":
        "اختيارياً حدّد الاندفاع (kB)، ثم انقر تطبيق الحد. انقر × لإزالة حد.",
    "Platform": "المنصة",
    "Please review before applying:": "راجع قبل التطبيق:",
    "Port %s participates only as trunk — it will not pass untagged traffic.":
        "المنفذ %s يشارك كـ Trunk فقط — لن يمرّر حركة بدون وسم.",
    "Port Control": "التحكم بالمنافذ",
    "Port Isolation": "عزل المنافذ",
    "Port Labels": "تسميات المنافذ",
    "Port Mirroring": "انعكاس المنافذ",
    "Port Status": "حالة المنافذ",
    "Port admin failed: %s": "فشلت إدارة المنفذ: %s",
    "Port admin state applied.": "تم تطبيق حالة إدارة المنفذ.",
    "Port isolation applied.": "تم تطبيق عزل المنافذ.",
    "Port labels saved.": "تم حفظ تسميات المنافذ.",
    "Port mirror saved.": "تم حفظ مرآة المنفذ.",
    "QoS delete failed: %s": "فشل حذف QoS: %s",
    "QoS failed: %s": "فشل QoS: %s",
    "RX": "RX",
    "Rate (kbit/s)": "المعدل (kbit/s)",
    "Rate Limits (QoS)": "حدود السرعة (QoS)",
    "Rate limit removed.": "تمت إزالة حد السرعة.",
    "Rate limit saved.": "تم حفظ حد السرعة.",
    "Read the confirmation dialog carefully — wrong VLANs can disconnect LuCI. Keep serial or alternate access ready.":
        "اقرأ مربع التأكيد بعناية — VLAN خاطئة قد تنقطع LuCI. جهّز وحدة تحكم تسلسلية أو وصولاً بديلاً.",
    "Refresh neighbors": "تحديث الجيران",
    "Remote port": "المنفذ البعيد",
    "Remove VLAN": "إزالة VLAN",
    "Remove VLAN %s": "إزالة VLAN %s",
    "Remove mirror": "إزالة المرآة",
    "Remove mirror for port %s?": "إزالة مرآة المنفذ %s؟",
    "Remove rate limit": "إزالة حد السرعة",
    "Remove rate limit for port %s?": "إزالة حد السرعة للمنفذ %s؟",
    "Root bridge ID:": "معرّف جسر الجذر:",
    "Runtime capabilities:": "قدرات وقت التشغيل:",
    "STP enabled": "STP مفعّل",
    "STP failed: %s": "فشل STP: %s",
    "STP settings applied.": "تم تطبيق إعدادات STP.",
    "Save cancelled.": "تم إلغاء الحفظ.",
    "Save failed: %s": "فشل الحفظ: %s",
    "Save labels": "احفظ التسميات",
    "Save labels failed: %s": "فشل حفظ التسميات: %s",
    "Select a port, set Ingress and/or Egress limit in kbit/s (0 = no limit in that direction).":
        "اختر منفذاً، حدّد حد الوارد و/أو الصادر بـ kbit/s (0 = بلا حد في ذلك الاتجاه).",
    "Select a port.": "اختر منفذاً.",
    "Select source and destination ports.": "اختر منافذ المصدر والوجهة.",
    "Set Rate (kbit/s) per port (default 512 when enabled). Click Apply storm control.":
        "حدّد المعدل (kbit/s) لكل منفذ (512 افتراضياً عند التفعيل). انقر تطبيق التحكم في عواصف البث.",
    "Set at least one non-zero rate.": "حدّد معدلاً واحداً على الأقل غير صفري.",
    "Skipping VLAN(s) with no ports assigned: %s": "تخطي VLAN بدون منافذ معيّنة: %s",
    "Source and destination must differ.": "يجب أن يختلف المصدر عن الوجهة.",
    "Spanning Tree (STP)": "Spanning Tree (STP)",
    "Speed": "السرعة",
    "Storm control applied.": "تم تطبيق التحكم في العواصف.",
    "Storm control failed: %s": "فشل التحكم في العواصف: %s",
    "Storm control: %s": "التحكم في العواصف: %s",
    "Storm control: unavailable (install kmod-sched-flower)":
        "التحكم في العواصف: غير متاح (ثبّت kmod-sched-flower)",
    "Supported modes": "الأوضاع المدعومة",
    "TX interval (sec)": "فترة TX (ث)",
    "The configured management VLAN %s is being removed.":
        "VLAN الإدارة المُعدّ %s يُزال.",
    "This target may not be a supported MT/IPQ DSA platform. Features may not work correctly.":
        "قد لا تكون هذه المنصة MT/IPQ DSA مدعومة. قد لا تعمل الميزات بشكل صحيح.",
    "To rename ports, use Port Labels. To disable a port, use Port Control.":
        "لإعادة تسمية المنافذ، استخدم تسميات المنافذ. لتعطيل منفذ، استخدم التحكم بالمنافذ.",
    "Trunk": "Trunk",
    "Trusted (allow DHCP server)": "موثوق (السماح بخادم DHCP)",
    "Use Save & Apply at the bottom of the page when saving VLAN or management VLAN changes.":
        "استخدم حفظ وتطبيق في أسفل الصفحة عند حفظ تغييرات VLAN أو VLAN الإدارة.",
    "Use this table to check link, speed, duplex, and packet counters (refreshes every 5 seconds).":
        "استخدم هذا الجدول للتحقق من الرابط والسرعة والازدواج وعدادات الحزم (يُحدَّث كل 5 ثوانٍ).",
    "VLAN %d already exists.": "VLAN %d موجود مسبقاً.",
    "VLAN %s has no access port — clients need one untagged port per VLAN.":
        "VLAN %s بلا منفذ وصول — يحتاج العملاء منفذاً واحداً بدون وسم لكل VLAN.",
    "VLAN %s removed.": "تمت إزالة VLAN %s.",
    "VLAN Matrix": "مصفوفة VLAN",
    "VLAN configuration saved. Network reloaded.": "تم حفظ إعداد VLAN. أُعيد تحميل الشبكة.",
    "VLAN filtering will be enabled on %s. Incorrect assignments can disconnect this LuCI session; keep serial or alternate access ready.":
        "سيُفعَّل فلتر VLAN على %s. التعيينات الخاطئة قد تنقطع جلسة LuCI؛ جهّز وحدة تحكم تسلسلية أو وصولاً بديلاً.",
    "VLAN filtering: ": "فلتر VLAN: ",
    "Via": "عبر",
    "lldpd not installed — install luci-app-wit-switch with LLDP dependency":
        "lldpd غير مثبت — ثبّت luci-app-wit-switch مع تبعية LLDP",
    "running": "يعمل",
    "stopped": "متوقف",
}


def extract_msgids(path: Path) -> list[str]:
    text = path.read_text(encoding="utf-8")
    found = re.findall(r"_\('((?:\\'|[^'])*)'\)|_\(\"((?:\\\"|[^\"])*)\"\)", text)
    strings = [a or b for a, b in found]
    strings = [s.replace("\\'", "'").replace('\\"', '"') for s in strings]
    strings.append("Wit-Switch")
    return sorted(set(strings))


def po_escape(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"')


def main() -> int:
    msgids = extract_msgids(JS)
    missing = [m for m in msgids if m not in AR]
    if missing:
        print("Missing translations:", file=sys.stderr)
        for m in missing:
            print(f"  {m!r}", file=sys.stderr)
        return 1

    OUT.parent.mkdir(parents=True, exist_ok=True)
    today = date.today().isoformat()
    lines = [
        'msgid ""',
        'msgstr ""',
        f'"Project-Id-Version: luci-app-wit-switch\\n"',
        f'"POT-Creation-Date: {today} 00:00+0000\\n"',
        f'"PO-Revision-Date: {today} 00:00+0000\\n"',
        '"Last-Translator: witswitch contributors\\n"',
        '"Language-Team: Arabic\\n"',
        '"Language: ar\\n"',
        '"MIME-Version: 1.0\\n"',
        '"Content-Type: text/plain; charset=UTF-8\\n"',
        '"Content-Transfer-Encoding: 8bit\\n"',
        '"Plural-Forms: nplurals=6; plural=n==0 ? 0 : n==1 ? 1 : n==2 ? 2 : n%100>=3 && n%100<=10 ? 3 : n%100>=11 ? 4 : 5;\\n"',
        "",
    ]
    for msgid in msgids:
        lines.append(f'msgid "{po_escape(msgid)}"')
        lines.append(f'msgstr "{po_escape(AR[msgid])}"')
        lines.append("")

    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"Wrote {len(msgids)} entries to {OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
