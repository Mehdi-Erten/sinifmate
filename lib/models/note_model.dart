import 'package:flutter/material.dart';

class NoteModel {
  final String id;
  final String title;
  final String courseName;
  final String date;
  final String status; // 'ai_ready', 'processing', 'pending'
  final int pageCount;
  final Color thumbColor;
  final Color iconColor;
  final String? content; // Fotoğraf/PDF'den çıkarılan metin

  const NoteModel({
    required this.id,
    required this.title,
    required this.courseName,
    required this.date,
    required this.status,
    required this.pageCount,
    required this.thumbColor,
    required this.iconColor,
    this.content,
  });

  NoteModel copyWith({String? status, String? content}) {
    return NoteModel(
      id: id,
      title: title,
      courseName: courseName,
      date: date,
      status: status ?? this.status,
      pageCount: pageCount,
      thumbColor: thumbColor,
      iconColor: iconColor,
      content: content ?? this.content,
    );
  }
}
