<?php

namespace App\Observers;

use App\Models\Group;
use App\Models\Message;
use App\Models\Conversation;
use Illuminate\Container\Attributes\Storage;

class MessageObserver
{
    // Handle the Message "created" event.
    public function created(Message $message): void
    {
        //
    }

    // Handle the Message "updated" event.
    public function updated(Message $message): void
    {
        //
    }

    // Handle the Message "deleted" event.
    public function deleting(Message $message): void
    {
        //
        $message->attachments->each(function ($attachment) {
            $dir = dirname($attachment->path);
            if (is_dir($dir)) {
                rmdir($dir);
                Storage::disk("public")->deleteDirectory($dir);
            }
        });

        $message->attachments()->delete();

        if ($message->group_id) {
            $group = Group::where('last_message_id', $message->id)->first();
            if ($group) {
                $prevMessage = Message::where('group_id', $message->group_id)
                    ->where('id', '!=', $message->id)
                    ->latest()
                    ->limit(1)
                    ->first();

                    if ($prevMessage) {
                        $group->last_message_id = $prevMessage->id;
                        $group->save();
                    } else {
                        $group->last_message_id = null;
                        $group->save();
                    }

            }
        }else{
            $conversation = Conversation::where('last_message_id', $message->id)->first();
            if ($conversation) {
                $prevMessage = Message::where(function ($query) use ($message) {
                    $query->where('sender_id', $message->sender_id)
                        ->where('receiver_id', $message->receiver_id)
                        ->Orwhere('sender_id', $message->receiver_id)
                        ->where('receiver_id', $message->sender_id);
                })
                ->where('id', '!=', $message->id)
                ->latest()
                ->limit(1)
                ->first();

                if ($prevMessage) {
                    $conversation->last_message_id = $prevMessage->id;
                    $conversation->save();
                    } else {
                        $conversation->last_message_id = null;
                        $conversation->save();
                    }
            }


        }
    }

}
