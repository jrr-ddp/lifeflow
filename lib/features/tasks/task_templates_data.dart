import 'package:flutter/material.dart';
import '../../data/models/task_item.dart';

class TaskTemplateItem {
  final String title;
  final String? description;
  final TaskType type;
  final TaskPriority priority;
  final int? dueDaysFromNow;

  const TaskTemplateItem({
    required this.title,
    this.description,
    this.type = TaskType.personal,
    this.priority = TaskPriority.medium,
    this.dueDaysFromNow,
  });
}

class TaskTemplate {
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final List<TaskTemplateItem> items;

  const TaskTemplate({
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.items,
  });
}

class TaskTemplatesData {
  static const List<TaskTemplate> templates = [
    TaskTemplate(
      name: 'Moving Checklist',
      description: '12 essential tasks for a smooth move',
      icon: Icons.home_outlined,
      color: Color(0xFF4A90E2),
      items: [
        TaskTemplateItem(title: 'Research moving companies', type: TaskType.personal, priority: TaskPriority.high, dueDaysFromNow: 30),
        TaskTemplateItem(title: 'Notify utilities about change of address', type: TaskType.personal, priority: TaskPriority.high, dueDaysFromNow: 14),
        TaskTemplateItem(title: 'Pack kitchen items', type: TaskType.personal, dueDaysFromNow: 3),
        TaskTemplateItem(title: 'Pack bedroom items', type: TaskType.personal, dueDaysFromNow: 3),
        TaskTemplateItem(title: 'Pack documents and valuables', type: TaskType.personal, priority: TaskPriority.high, dueDaysFromNow: 2),
        TaskTemplateItem(title: 'Update address with bank', type: TaskType.financial, priority: TaskPriority.high, dueDaysFromNow: 7),
        TaskTemplateItem(title: 'Cancel/transfer internet service', type: TaskType.personal, dueDaysFromNow: 7),
        TaskTemplateItem(title: 'Transfer medical records', type: TaskType.health, dueDaysFromNow: 14),
        TaskTemplateItem(title: 'Notify employer of new address', type: TaskType.work, dueDaysFromNow: 7),
        TaskTemplateItem(title: 'Clean old place after moving', type: TaskType.personal),
        TaskTemplateItem(title: 'Set up new home essentials', type: TaskType.shopping, dueDaysFromNow: 1),
        TaskTemplateItem(title: 'Register with local services', type: TaskType.personal, dueDaysFromNow: 14),
      ],
    ),
    TaskTemplate(
      name: 'Weekly Review',
      description: '6 tasks for a productive weekly review',
      icon: Icons.calendar_view_week_outlined,
      color: Color(0xFF27AE60),
      items: [
        TaskTemplateItem(title: 'Review last week\'s completed tasks', type: TaskType.work),
        TaskTemplateItem(title: 'Check upcoming bills and payments', type: TaskType.financial, priority: TaskPriority.high),
        TaskTemplateItem(title: 'Update task list for next week', type: TaskType.work),
        TaskTemplateItem(title: 'Review budget and expenses', type: TaskType.financial),
        TaskTemplateItem(title: 'Plan grocery shopping', type: TaskType.shopping, dueDaysFromNow: 2),
        TaskTemplateItem(title: 'Schedule any appointments needed', type: TaskType.appointment),
      ],
    ),
    TaskTemplate(
      name: 'Doctor Visit',
      description: '5 tasks to prepare for a medical appointment',
      icon: Icons.local_hospital_outlined,
      color: Color(0xFFE74C3C),
      items: [
        TaskTemplateItem(title: 'List current medications to discuss', type: TaskType.health, priority: TaskPriority.high),
        TaskTemplateItem(title: 'Write down symptoms and concerns', type: TaskType.health, priority: TaskPriority.high),
        TaskTemplateItem(title: 'Bring insurance card and ID', type: TaskType.health),
        TaskTemplateItem(title: 'Collect previous test results', type: TaskType.health),
        TaskTemplateItem(title: 'Arrange transport to clinic', type: TaskType.appointment),
      ],
    ),
    TaskTemplate(
      name: 'Birthday Planning',
      description: '7 tasks to plan a great birthday celebration',
      icon: Icons.cake_outlined,
      color: Color(0xFFE67E22),
      items: [
        TaskTemplateItem(title: 'Create guest list', type: TaskType.personal, priority: TaskPriority.high, dueDaysFromNow: 14),
        TaskTemplateItem(title: 'Book venue or plan location', type: TaskType.appointment, priority: TaskPriority.high, dueDaysFromNow: 10),
        TaskTemplateItem(title: 'Send invitations', type: TaskType.personal, dueDaysFromNow: 7),
        TaskTemplateItem(title: 'Order or plan birthday cake', type: TaskType.shopping, dueDaysFromNow: 3),
        TaskTemplateItem(title: 'Buy decorations', type: TaskType.shopping, dueDaysFromNow: 2),
        TaskTemplateItem(title: 'Prepare food/catering', type: TaskType.personal, dueDaysFromNow: 1),
        TaskTemplateItem(title: 'Buy gift for birthday person', type: TaskType.shopping, priority: TaskPriority.high, dueDaysFromNow: 3),
      ],
    ),
    TaskTemplate(
      name: 'Project Launch',
      description: '8 tasks to successfully launch a project',
      icon: Icons.rocket_launch_outlined,
      color: Color(0xFF9B59B6),
      items: [
        TaskTemplateItem(title: 'Finalize project scope and deliverables', type: TaskType.work, priority: TaskPriority.urgent),
        TaskTemplateItem(title: 'Assign team responsibilities', type: TaskType.work, priority: TaskPriority.high),
        TaskTemplateItem(title: 'Set up project tracking board', type: TaskType.work),
        TaskTemplateItem(title: 'Schedule kickoff meeting', type: TaskType.appointment, priority: TaskPriority.high),
        TaskTemplateItem(title: 'Create communication plan', type: TaskType.work),
        TaskTemplateItem(title: 'Prepare launch presentation', type: TaskType.work, priority: TaskPriority.high),
        TaskTemplateItem(title: 'Run final QA/testing', type: TaskType.work, priority: TaskPriority.urgent),
        TaskTemplateItem(title: 'Send launch announcement', type: TaskType.work),
      ],
    ),
    TaskTemplate(
      name: 'Travel Preparation',
      description: '10 tasks for a well-prepared trip',
      icon: Icons.flight_outlined,
      color: Color(0xFF16A085),
      items: [
        TaskTemplateItem(title: 'Book flights and accommodation', type: TaskType.personal, priority: TaskPriority.urgent, dueDaysFromNow: 30),
        TaskTemplateItem(title: 'Check passport validity (6+ months)', type: TaskType.personal, priority: TaskPriority.high, dueDaysFromNow: 14),
        TaskTemplateItem(title: 'Apply for visa if required', type: TaskType.personal, priority: TaskPriority.urgent, dueDaysFromNow: 21),
        TaskTemplateItem(title: 'Get travel insurance', type: TaskType.financial, priority: TaskPriority.high, dueDaysFromNow: 7),
        TaskTemplateItem(title: 'Notify bank of travel dates', type: TaskType.financial, dueDaysFromNow: 3),
        TaskTemplateItem(title: 'Exchange or order foreign currency', type: TaskType.financial, dueDaysFromNow: 3),
        TaskTemplateItem(title: 'Pack luggage and check weight limits', type: TaskType.personal, dueDaysFromNow: 1),
        TaskTemplateItem(title: 'Download offline maps', type: TaskType.personal),
        TaskTemplateItem(title: 'Print/save travel documents', type: TaskType.personal, priority: TaskPriority.high, dueDaysFromNow: 1),
        TaskTemplateItem(title: 'Arrange pet/house care', type: TaskType.personal, dueDaysFromNow: 3),
      ],
    ),
  ];
}
