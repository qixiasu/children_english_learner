#!/usr/bin/env python3
"""
CSV 批量转换为 sentences.json 脚本
使用方法:
1. 在 Excel/Google Sheets 中按照模板填写句子
2. 导出为 CSV 格式
3. 运行: python scripts/csv_to_json.py your_sentences.csv [--audio-source DIR]
4. 输出会覆盖 assets/data/sentences.json
5. 如果指定 --audio-source，则自动整理音频文件到 assets/audio/{category}/
"""

import csv
import json
import shutil
import sys
from pathlib import Path
from typing import Any

# 默认分类配置（可以根据你的需要修改）
DEFAULT_CATEGORIES = [
    {
        "id": "animals",
        "name": "动物世界",
        "icon": "🐶",
        "description": "学习各种动物的英语表达"
    },
    {
        "id": "family",
        "name": "家庭生活",
        "icon": "🏠",
        "description": "学习家庭成员的英语表达"
    },
    {
        "id": "school",
        "name": "学校生活",
        "icon": "🏫",
        "description": "学习学校相关英语表达"
    },
    {
        "id": "food",
        "name": "食物水果",
        "icon": "🍎",
        "description": "学习食物和水果的英语表达"
    },
    {
        "id": "transport",
        "name": "交通工具",
        "icon": "🚗",
        "description": "学习交通工具的英语表达"
    },
    {
        "id": "colors",
        "name": "颜色形状",
        "icon": "🎨",
        "description": "学习颜色和形状的英语表达"
    },
    {
        "id": "daily",
        "name": "日常生活",
        "icon": "📅",
        "description": "日常生活常用表达"
    }
]

DEFAULT_DIFFICULTY = 1


def csv_to_json(
    csv_path: str,
    output_path: str,
    categories: list[dict[str, str]] | None = None,
) -> dict[str, Any]:
    """Convert CSV to sentences.json format"""

    if categories is None:
        categories = DEFAULT_CATEGORIES

    sentences = []
    category_set = {cat['id'] for cat in categories}

    with open(csv_path, 'r', encoding='utf-8') as f:
        reader = csv.DictReader(f)
        for i, row in enumerate(reader, 1):
            # 读取 CSV 列，安全处理 None 值
            def safe_strip(value):
                return value.strip() if value is not None else ''

            sentence_id = safe_strip(row.get('id'))
            text = safe_strip(row.get('text'))
            translation_zh = safe_strip(row.get('translation_zh'))  # 中文翻译
            category = safe_strip(row.get('category'))
            difficulty_str = safe_strip(row.get('difficulty')) or str(DEFAULT_DIFFICULTY)
            keywords = safe_strip(row.get('keywords'))
            audio_filename = safe_strip(row.get('audio_filename'))

            # 跳过空行
            if not text:
                continue

            # 如果没有提供 id，自动生成
            if not sentence_id:
                sentence_id = f"{category}_{i:03d}"

            # 如果没有提供 audio_filename，使用 id.mp3
            if not audio_filename:
                audio_filename = f"{sentence_id}.mp3"

            # 构建 audio_path
            audio_path = f"assets/audio/{category}/{audio_filename}"

            # 处理 difficulty
            try:
                difficulty = int(difficulty_str)
            except ValueError:
                difficulty = DEFAULT_DIFFICULTY

            # 处理 keywords
            if keywords:
                keywords_list = [k.strip() for k in keywords.split(',') if k.strip()]
            else:
                keywords_list = []

            # 检查 category 是否存在
            if category not in category_set:
                print(f"WARNING: 分类 '{category}' 不在分类列表中，请检查拼写")

            sentence = {
                "id": sentence_id,
                "text": text,
                "audio_path": audio_path,
                "category": category,
                "difficulty": difficulty,
                "keywords": keywords_list
            }

            # 只有当翻译不为空时才添加到 JSON（向后兼容）
            if translation_zh:
                sentence["translation_zh"] = translation_zh

            sentences.append(sentence)

    # 构建最终 JSON
    output = {
        "categories": categories,
        "sentences": sentences
    }

    # 写入文件
    with open(output_path, 'w', encoding='utf-8') as f:
        json.dump(output, f, ensure_ascii=False, indent=2)

    print("转换完成！")
    print(f"   分类: {len(categories)} 个")
    print(f"   句子: {len(sentences)} 个")
    print(f"   输出: {output_path}")

    return output


def parse_audio_csv_mapping(csv_path: str) -> dict[str, str]:
    """解析 CSV，建立 audio_filename -> category 的映射"""
    mapping: dict[str, str] = {}

    with open(csv_path, 'r', encoding='utf-8') as f:
        reader = csv.DictReader(f)
        for row in reader:
            audio_filename = row.get('audio_filename', '').strip()
            category = row.get('category', '').strip()
            if audio_filename and category:
                mapping[audio_filename] = category

    return mapping


def organize_audio_files(
    csv_path: str,
    audio_source_dir: str,
) -> dict[str, int]:
    """按照 CSV 中的 category 整理音频文件到 assets/audio/{category}/ 目录

    Returns:
        包含操作结果的字典: {copied: int, skipped: int, failed: int}
    """
    audio_source = Path(audio_source_dir)
    audio_dest_base = Path("assets/audio")

    # 解析 CSV 获取 audio_filename -> category 映射
    mapping = parse_audio_csv_mapping(csv_path)

    if not mapping:
        print("WARNING: CSV 中未找到音频文件映射")
        return {"copied": 0, "skipped": 0, "failed": 0}

    results = {"copied": 0, "skipped": 0, "failed": 0}

    for audio_filename, category in mapping.items():
        source_file = audio_source / audio_filename
        dest_dir = audio_dest_base / category
        dest_file = dest_dir / audio_filename

        # 检查源文件是否存在
        if not source_file.exists():
            print(f"  SKIP: 源文件不存在 {source_file}")
            results["skipped"] += 1
            continue

        # 创建目标目录
        dest_dir.mkdir(parents=True, exist_ok=True)

        # 复制文件（覆盖已存在的文件）
        try:
            shutil.copy2(source_file, dest_file)
            print(f"  COPIED: {audio_filename} -> {category}/")
            results["copied"] += 1
        except Exception as e:
            print(f"  FAILED: {audio_filename} -> {e}")
            results["failed"] += 1

    return results


def main():
    # 简单参数解析
    if len(sys.argv) < 2:
        print(__doc__)
        print("\nCSV 格式要求（表头必须是这几列）:")
        print("id,text,translation_zh,category,difficulty,keywords,audio_filename")
        print("\n示例:")
        print("animal_001,The cat is sleeping.,小猫正在睡觉。,animals,1,cat sleep animal,animal_001.mp3")
        print("\n说明:")
        print(" - id: 可选，留空自动生成 {category}_{编号}")
        print(" - text: 必填，英文句子")
        print(" - translation_zh: 可选，中文翻译")
        print(" - category: 必填，必须和分类ID一致")
        print(" - difficulty: 可选，默认 1 (1=简单, 2=中等, 3=难)")
        print(" - keywords: 可选，逗号分隔关键词")
        print(" - audio_filename: 可选，留空会用 id.mp3")
        print("\n选项:")
        print(" --audio-source DIR    指定源音频目录，自动整理音频文件到分类目录")
        sys.exit(1)

    csv_path = None
    audio_source_dir = None

    # 解析参数
    args = sys.argv[1:]
    i = 0
    while i < len(args):
        if args[i] == "--audio-source" and i + 1 < len(args):
            audio_source_dir = args[i + 1]
            i += 2
        elif not args[i].startswith("--") and csv_path is None:
            csv_path = args[i]
            i += 1
        else:
            print(f"ERROR: 未知参数 {args[i]}")
            sys.exit(1)

    if not csv_path:
        print("ERROR: 请指定 CSV 文件路径")
        sys.exit(1)

    output_path = "assets/data/sentences.json"

    if not Path(csv_path).exists():
        print(f"ERROR: 文件不存在 {csv_path}")
        sys.exit(1)

    # 生成 JSON
    csv_to_json(csv_path, output_path)

    # 如果指定了音频源目录，则整理音频文件
    if audio_source_dir:
        print("\n开始整理音频文件...")
        print(f"   源目录: {audio_source_dir}")

        if not Path(audio_source_dir).exists():
            print(f"ERROR: 音频源目录不存在 {audio_source_dir}")
            sys.exit(1)

        results = organize_audio_files(csv_path, audio_source_dir)

        print("\n音频整理完成!")
        print(f"   复制: {results['copied']} 个")
        print(f"   跳过: {results['skipped']} 个")
        print(f"   失败: {results['failed']} 个")

if __name__ == "__main__":
    main()
